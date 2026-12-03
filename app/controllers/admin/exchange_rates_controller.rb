module Admin
  # Settings of currencies: shows the exchange rates in use and lets the
  # administrator refresh them, pin a rate manually or return to automatic
  # updates.
  class ExchangeRatesController < BaseController
    before_action :set_currency, only: :update

    def index
      @rates = ExchangeRate.all.index_by(&:currency)
      @codes = Currency.foreign_codes
    end

    def update
      if params[:automatic]
        ExchangeRate.where(currency: @currency).update_all(manual: false)
        UpdateExchangeRatesJob.perform_now
        redirect_to admin_exchange_rates_path, notice: "#{@currency} is updated automatically again."
      elsif ExchangeRate.set_manually(@currency, params[:rate])
        redirect_to admin_exchange_rates_path, notice: "The rate of #{@currency} was set manually."
      else
        redirect_to admin_exchange_rates_path, alert: "The rate must be a positive number, e.g. 24.35."
      end
    end

    def refresh
      result = UpdateExchangeRatesJob.perform_now

      if result&.success?
        redirect_to admin_exchange_rates_path, notice: "Exchange rates are up to date."
      else
        redirect_to admin_exchange_rates_path, alert: "The rates could not be downloaded. The previous rates stay in use."
      end
    end

    private
      # Only currencies the shop is configured to sell in can be changed.
      def set_currency
        @currency = Currency.foreign_codes.find { |code| code == params[:currency] }

        raise ActiveRecord::RecordNotFound if @currency.nil?
      end
  end
end
