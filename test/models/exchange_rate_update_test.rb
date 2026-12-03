require "test_helper"
require "net/http"

class ExchangeRateUpdateTest < ActiveSupport::TestCase
  NBS = "https://nbs.example/rates".freeze
  ECB = "https://ecb.example/rates".freeze

  def feed(rate: "24,337", date: Date.current, currency: "CZK")
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <gesmes:Envelope xmlns:gesmes="http://www.gesmes.org/xml/2002-08-01" xmlns="http://www.ecb.int/vocabulary/2002-08-01/eurofxref">
        <Cube>
          <Cube time="#{date}">
            <Cube currency="USD" rate="1,0856"/>
            <Cube currency="#{currency}" rate="#{rate}"/>
          </Cube>
        </Cube>
      </gesmes:Envelope>
    XML
  end

  def update(responses)
    fetcher = lambda do |url|
      response = responses.fetch(url)
      response.is_a?(Exception) ? raise(response) : response
    end

    ExchangeRateUpdate.new(fetcher: fetcher, sources: { "NBS" => NBS, "ECB" => ECB }).call
  end

  test "stores the downloaded rate and the shop starts using it" do
    assert_equal BigDecimal("25.2"), Currency.find("CZK").rate

    result = update(NBS => feed)

    assert result.success?
    assert_equal({ "CZK" => BigDecimal("24.337") }, result.updated)
    rate = ExchangeRate.find_by!(currency: "CZK")
    assert_equal "NBS", rate.source
    assert_equal Date.current, rate.valid_on
    assert_equal BigDecimal("24.337"), Currency.find("CZK").rate
  end

  test "accepts both a decimal comma and a decimal point" do
    update(NBS => feed(rate: "24.337"))

    assert_equal BigDecimal("24.337"), ExchangeRate.find_by!(currency: "CZK").rate
  end

  test "falls back to the second source when the first one is down" do
    result = update(NBS => Net::ReadTimeout.new, ECB => feed(rate: "24.5"))

    assert result.success?
    assert_equal "ECB", ExchangeRate.find_by!(currency: "CZK").source
    assert_equal 1, result.errors.size
  end

  test "does not ask the second source when the first one succeeded" do
    result = update(NBS => feed)

    assert result.success?
    assert_empty result.errors
  end

  test "keeps the previous rate when every source fails" do
    ExchangeRate.create!(currency: "CZK", rate: "24.1", valid_on: Date.yesterday, source: "NBS")

    result = update(NBS => SocketError.new("no network"), ECB => Net::OpenTimeout.new)

    assert_not result.success?
    assert_equal 2, result.errors.size
    assert_equal BigDecimal("24.1"), Currency.find("CZK").rate
  end

  test "uses the configured rate when nothing was ever downloaded" do
    result = update(NBS => SocketError.new, ECB => SocketError.new)

    assert_not result.success?
    assert_equal 0, ExchangeRate.count
    assert_equal BigDecimal("25.2"), Currency.find("CZK").rate
  end

  test "rejects malformed documents" do
    [ "", "not xml at all", "<html><body>Service unavailable</body></html>", "<Cube><Cube time='nonsense'/></Cube>" ].each do |body|
      result = update(NBS => body, ECB => body)

      assert_not result.success?, body
      assert_equal 0, ExchangeRate.count
    end
  end

  test "rejects zero, negative, non-numeric and missing rates" do
    [ "0", "-24,3", "abc", "", "1e5", "24,3,3" ].each do |rate|
      result = update(NBS => feed(rate: rate), ECB => feed(rate: rate))

      assert_not result.success?, rate
      assert_equal 0, ExchangeRate.count
    end

    result = update(NBS => feed(currency: "PLN"), ECB => feed(currency: "PLN"))
    assert_not result.success?
    assert_match(/missing/, result.rejected["CZK"])
  end

  test "rejects a rate that differs too much from the one in use" do
    ExchangeRate.create!(currency: "CZK", rate: "24.3", valid_on: Date.yesterday, source: "NBS")

    result = update(NBS => feed(rate: "2,43"), ECB => feed(rate: "243"))

    assert_not result.success?
    assert_match(/differs too much/, result.rejected["CZK"])
    assert_equal BigDecimal("24.3"), ExchangeRate.find_by!(currency: "CZK").rate
  end

  test "a suspicious first source does not prevent using a sane second one" do
    result = update(NBS => feed(rate: "2,43"), ECB => feed(rate: "24.4"))

    assert result.success?
    assert_empty result.rejected
    assert_equal BigDecimal("24.4"), ExchangeRate.find_by!(currency: "CZK").rate
  end

  test "rejects rates that are too old or dated in the future" do
    [ 30.days.ago.to_date, 5.days.from_now.to_date ].each do |date|
      result = update(NBS => feed(date: date), ECB => feed(date: date))

      assert_not result.success?
      assert_equal 0, ExchangeRate.count
    end
  end

  test "does not replace a newer rate with an older one" do
    ExchangeRate.create!(currency: "CZK", rate: "24.3", valid_on: Date.current, source: "NBS")

    update(NBS => feed(rate: "24,9", date: 3.days.ago.to_date))

    assert_equal BigDecimal("24.3"), ExchangeRate.find_by!(currency: "CZK").rate
  end

  test "a rate set manually is not overwritten" do
    assert ExchangeRate.set_manually("CZK", "26,5")

    result = update(NBS => feed)

    assert result.success?
    assert_equal [ "CZK" ], result.skipped
    assert_empty result.updated
    assert_equal BigDecimal("26.5"), Currency.find("CZK").rate
  end

  test "manual rate must be a positive number" do
    [ "0", "-1", "abc", "", "1e3" ].each do |value|
      assert_not ExchangeRate.set_manually("CZK", value), value
    end

    assert_equal 0, ExchangeRate.count
  end

  test "running twice gives the same result" do
    2.times { update(NBS => feed) }

    assert_equal 1, ExchangeRate.count
    assert_equal BigDecimal("24.337"), ExchangeRate.first.rate
  end

  test "real downloads allow only HTTPS" do
    result = ExchangeRateUpdate.new(sources: { "X" => "http://insecure.example/rates" }).call

    assert_not result.success?
    assert_match(/only HTTPS/, result.errors.first)
  end

  test "an existing order is not affected by a rate change" do
    cart = Cart.new({})
    cart.add(products(:guitar), 1)
    order = Order.place(cart: cart, currency: Currency.find("CZK"), attributes: {
      customer_name: "Jana Nováková", email: "jana@example.com", street: "Hlavná 1", city: "Bratislava", postal_code: "811 01"
    })

    update(NBS => feed)

    assert_equal BigDecimal("25.2"), order.reload.exchange_rate
    assert_equal 703_080, order.total_cents
    assert_equal "7 030,80 Kč", order.currency_object.format(order.total_cents)
  end
end
