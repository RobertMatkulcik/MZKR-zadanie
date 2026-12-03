# Language and currency chosen by the visitor, remembered in the session and
# limited to what is enabled in the shop settings.
module Preferences
  extend ActiveSupport::Concern

  included do
    around_action :switch_locale
    helper_method :current_currency, :currencies, :shop_settings
  end

  private
    # Loaded once per request.
    def shop_settings
      @shop_settings ||= ShopSettings.load
    end

    def switch_locale(&action)
      locale = session[:locale].to_s
      locale = shop_settings.default_locale unless shop_settings.locales.include?(locale)

      I18n.with_locale(locale, &action)
    end

    # Enabled currencies. Loaded once per request, so every price on a page
    # uses the same rates.
    def currencies
      @currencies ||= Currency.all.select { |currency| shop_settings.currencies.include?(currency.code) }
    end

    def current_currency
      @current_currency ||= currencies.find { |currency| currency.code == session[:currency] } ||
                            currencies.find { |currency| currency.code == shop_settings.default_currency } ||
                            currencies.first
    end
end
