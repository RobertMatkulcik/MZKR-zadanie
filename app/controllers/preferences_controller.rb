# Switches the language and the currency of the storefront.
class PreferencesController < ApplicationController
  def update
    # Only known values are stored; anything else is ignored.
    if I18n.available_locales.map(&:to_s).include?(params[:locale])
      session[:locale] = params[:locale]
    end

    if currencies.any? { |currency| currency.code == params[:currency] }
      session[:currency] = params[:currency]
    end

    redirect_back_or_to root_path
  end
end
