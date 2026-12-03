# Latest downloaded rate of a currency against the euro (units per 1 EUR).
class ExchangeRate < ApplicationRecord
  validates :currency, presence: true, uniqueness: true, format: { with: /\A[A-Z]{3}\z/ }
  validates :rate, numericality: { greater_than: 0 }
  validates :valid_on, :source, presence: true

  MANUAL_SOURCE = "manual"
  RATE_FORMAT = /\A\d{1,6}(\.\d{1,6})?\z/

  scope :manual, -> { where(manual: true) }

  # Pins the rate of a currency to a value entered by an administrator.
  # Returns false when the value is not a positive decimal number.
  def self.set_manually(currency, value)
    normalized = value.to_s.strip.tr(",", ".")
    return false unless normalized.match?(RATE_FORMAT) && BigDecimal(normalized).positive?

    find_or_initialize_by(currency: currency)
      .update(rate: BigDecimal(normalized), manual: true, source: MANUAL_SOURCE, valid_on: Date.current)
  end

  # { "CZK" => 24.337 }. Never raises: if the table cannot be read, the shop
  # carries on with the rates from the configuration.
  def self.current
    pluck(:currency, :rate).to_h
  rescue ActiveRecord::ActiveRecordError => error
    Rails.logger.error("Exchange rates could not be loaded: #{error.class}: #{error.message}")
    {}
  end
end
