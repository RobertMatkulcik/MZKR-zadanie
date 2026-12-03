require "net/http"

# Downloads the daily euro reference rates and stores them in ExchangeRate.
#
# The update is defensive by design - a failed or suspicious download must
# never damage the rates the shop is using:
#
# * sources are tried in order (the National Bank of Slovakia, then the
#   European Central Bank it takes the rates from) and the first usable one wins,
# * requests have short timeouts, HTTPS only, and the response size is limited,
# * a rate is accepted only if it is a positive number and does not differ
#   from the rate currently in use by more than MAX_CHANGE,
# * each currency is updated independently, so one bad value does not block
#   the others,
# * a rate set manually by an administrator is never overwritten,
# * nothing is ever deleted; when everything fails the previous rates stay.
#
# #call never raises. It returns a Result describing what happened.
class ExchangeRateUpdate
  SOURCES = {
    "NBS" => "https://nbs.sk/export/sk/exchange-rate/latest/xml",
    "ECB" => "https://www.ecb.europa.eu/stats/eurofxref/eurofxref-daily.xml"
  }.freeze

  TIMEOUT = 5 # seconds, for opening the connection and for reading
  MAX_BODY_SIZE = 1.megabyte
  # Reference rates move by fractions of a percent a day. A bigger jump means
  # a broken feed rather than a real change.
  MAX_CHANGE = 0.2
  # Rates published longer ago than this are not trusted.
  MAX_AGE = 10.days

  Result = Data.define(:updated, :rejected, :errors, :skipped) do
    # True when every currency that should have been updated was updated.
    def success?
      rejected.empty? && (updated.any? || errors.empty?)
    end
  end

  # +fetcher+ takes a URL and returns the response body; injectable for tests.
  def initialize(fetcher: method(:download), sources: SOURCES)
    @fetcher = fetcher
    @sources = sources
  end

  def call
    updated = {}
    rejected = {}
    errors = []
    skipped = []

    begin
      skipped = ExchangeRate.manual.pluck(:currency)
      wanted = Currency.foreign_codes - skipped

      @sources.each do |source, url|
        break if (wanted - updated.keys).empty?

        begin
          valid_on, rates = parse(@fetcher.call(url))
          check_freshness(valid_on)

          (wanted - updated.keys).each do |code|
            reason = store(code, rates[code], valid_on, source)

            if reason
              rejected[code] = "#{source}: #{reason}"
            else
              updated[code] = rates[code]
              rejected.delete(code)
            end
          end
        rescue StandardError => error
          errors << "#{source}: #{error.class}: #{error.message}"
        end
      end
    rescue StandardError => error
      errors << "#{error.class}: #{error.message}"
    end

    Result.new(updated: updated, rejected: rejected, errors: errors, skipped: skipped).tap { |result| log(result) }
  end

  private
    def download(url)
      uri = URI.parse(url)
      raise ArgumentError, "only HTTPS sources are allowed" unless uri.is_a?(URI::HTTPS)

      response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: TIMEOUT, read_timeout: TIMEOUT) do |http|
        http.get(uri.request_uri)
      end

      raise "unexpected response #{response.code}" unless response.is_a?(Net::HTTPSuccess)
      raise "response is too large" if response.body.to_s.bytesize > MAX_BODY_SIZE

      response.body
    end

    # Both sources publish the same ECB format:
    #   <Cube time="2026-12-02"><Cube currency="CZK" rate="24,337"/>...</Cube>
    # The NBS uses a decimal comma, the ECB a decimal point.
    def parse(body)
      document = Nokogiri::XML(body.to_s) { |config| config.strict.nonet }
      document.remove_namespaces!

      day = document.at_xpath("//Cube[@time]") or raise "no dated rates in the document"
      valid_on = Date.iso8601(day["time"])

      rates = day.xpath("Cube[@currency][@rate]").to_h do |node|
        [ node["currency"], parse_rate(node["rate"]) ]
      end

      [ valid_on, rates ]
    end

    def parse_rate(text)
      normalized = text.to_s.strip.tr(",", ".")

      normalized.match?(/\A\d{1,9}(\.\d{1,9})?\z/) ? BigDecimal(normalized) : nil
    end

    def check_freshness(valid_on)
      raise "rates are dated in the future (#{valid_on})" if valid_on > Date.current + 1
      raise "rates are too old (#{valid_on})" if valid_on < MAX_AGE.ago.to_date
    end

    # Stores the rate and returns nil, or returns the reason it was rejected.
    def store(code, rate, valid_on, source)
      return "rate is missing or malformed" if rate.nil?
      return "rate is not positive" unless rate.positive?

      record = ExchangeRate.find_or_initialize_by(currency: code)
      reference = record.rate || Currency.configured_rate(code)

      if reference && ((rate - reference).abs / reference) > MAX_CHANGE
        return "rate #{rate.to_s('F')} differs too much from #{reference.to_s('F')}"
      end

      # Never replace a newer rate with an older one.
      return nil if record.persisted? && record.valid_on > valid_on

      record.update!(rate: rate, valid_on: valid_on, source: source, manual: false)
      nil
    rescue ActiveRecord::ActiveRecordError => error
      "could not be saved (#{error.class})"
    end

    def log(result)
      result.updated.each { |code, rate| Rails.logger.info("Exchange rate updated: 1 EUR = #{rate.to_s('F')} #{code}") }
      result.rejected.each { |code, reason| Rails.logger.warn("Exchange rate for #{code} rejected - #{reason}") }
      result.errors.each { |message| Rails.logger.warn("Exchange rate source failed - #{message}") }
      result.skipped.each { |code| Rails.logger.info("Exchange rate for #{code} is set manually; not updated") }

      Rails.logger.error("Exchange rates were not updated; keeping the previous rates") unless result.success?
    end
end
