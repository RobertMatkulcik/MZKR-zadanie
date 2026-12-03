# Language and currency chosen by the visitor, remembered in the session.
module Preferences
  extend ActiveSupport::Concern

  included do
    around_action :switch_locale
    helper_method :current_currency, :currencies
  end

  private
    def switch_locale(&action)
      locale = session[:locale].to_s
      locale = I18n.default_locale unless I18n.available_locales.map(&:to_s).include?(locale)

      I18n.with_locale(locale, &action)
    end

    def current_currency
      @current_currency ||= currencies.find { |currency| currency.code == session[:currency] } || currencies.first
    end

    # Loaded once per request, so every price on a page uses the same rates.
    def currencies
      @currencies ||= Currency.all
    end
end
