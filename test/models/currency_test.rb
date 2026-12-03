require "test_helper"

class CurrencyTest < ActiveSupport::TestCase
  test "base currency is the euro with rate 1" do
    assert_equal "EUR", Currency.base.code
    assert_equal 1, Currency.base.rate
    assert_equal 27900, Currency.base.convert(27900)
  end

  test "finds a currency by code and returns nil for an unknown one" do
    assert_equal "CZK", Currency.find("CZK").code
    assert_nil Currency.find("XXX")
    assert_nil Currency.find(nil)
  end

  test "converts base cents with the exchange rate and rounds to whole cents" do
    czk = Currency.new(code: "CZK", unit: "Kč", rate: "25.2")

    assert_equal 703_080, czk.convert(27_900)
    assert_equal 25, czk.convert(1)
    assert_equal 16_380, czk.convert(650)
  end

  test "formats amounts" do
    assert_equal "279,00 €", Currency.base.format(27_900)
    assert_equal "7 030,80 Kč", Currency.find("CZK").format(703_080)
  end
end
