module Admin
  # Languages and currencies offered in the storefront.
  class SettingsController < BaseController
    def update
      error = ShopSettings.update(
        locales: params[:locales], default_locale: params[:default_locale],
        currencies: params[:currencies], default_currency: params[:default_currency]
      )

      if error
        redirect_to admin_exchange_rates_path, alert: error
      else
        redirect_to admin_exchange_rates_path, notice: "Settings were saved."
      end
    end
  end
end
