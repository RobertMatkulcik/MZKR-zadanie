# Refreshes exchange rates from the central bank. Safe to run at any time and
# as often as needed: it is idempotent and a failure leaves the previous rates
# in place (see ExchangeRateUpdate).
class UpdateExchangeRatesJob < ApplicationJob
  queue_as :default

  def perform
    ExchangeRateUpdate.new.call
  rescue StandardError => error
    # Last line of defence: the job must not crash its runner.
    Rails.logger.error("Exchange rate update failed unexpectedly: #{error.class}: #{error.message}")
    nil
  end
end
