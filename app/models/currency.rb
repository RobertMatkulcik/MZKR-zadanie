# A currency the customer can shop in. Catalogue prices are stored in the base
# currency (EUR) and converted with a fixed rate from config/currencies.yml.
class Currency
  BASE_CODE = "EUR"

  attr_reader :code, :unit, :rate

  def self.all
    @all ||= Rails.application.config_for(:currencies).map do |code, settings|
      new(code: code.to_s, unit: settings[:unit], rate: settings[:rate])
    end
  end

  def self.find(code)
    all.find { |currency| currency.code == code.to_s }
  end

  def self.base
    find(BASE_CODE)
  end

  def initialize(code:, unit:, rate:)
    @code = code
    @unit = unit
    @rate = rate.to_d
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
