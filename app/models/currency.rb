# A currency the customer can shop in. Catalogue prices are stored in the base
# currency (EUR) and converted with an exchange rate.
#
# The rate is the latest one downloaded from the central bank (ExchangeRate).
# The rate in config/currencies.yml is a fallback used until the first
# successful download, so the shop always has a usable rate.
class Currency
  BASE_CODE = "EUR"

  attr_reader :code, :unit, :rate

  def self.all
    downloaded = ExchangeRate.current

    settings.map do |code, options|
      rate = code == BASE_CODE ? 1 : downloaded.fetch(code, options[:rate])
      new(code: code, unit: options[:unit], rate: rate)
    end
  end

  def self.find(code)
    all.find { |currency| currency.code == code.to_s }
  end

  def self.base
    find(BASE_CODE)
  end

  # Codes of the currencies whose rate has to be downloaded.
  def self.foreign_codes
    settings.keys - [ BASE_CODE ]
  end

  # Fallback rate from the configuration.
  def self.configured_rate(code)
    settings.dig(code.to_s, :rate)&.to_d
  end

  def self.settings
    @settings ||= Rails.application.config_for(:currencies).to_h.transform_keys(&:to_s)
  end

  def initialize(code:, unit:, rate:)
    @code = code
    @unit = unit
    @rate = rate.to_d
  end

  def ==(other)
    other.is_a?(Currency) && other.code == code
  end

  # Converts an amount in base currency cents to this currency's cents.
  def convert(base_cents)
    (base_cents * rate).round
  end

  # Formats an amount given in this currency's cents, e.g. "1 290,00 €".
  def format(cents)
    ActiveSupport::NumberHelper.number_to_currency(
      cents / 100.0, unit: unit, format: "%n %u", separator: ",", delimiter: " "
    )
  end
end
