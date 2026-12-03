# Switches the language and the currency of the storefront.
class PreferencesController < ApplicationController
  def update
    # Only enabled values are stored; anything else is ignored.
    session[:locale] = params[:locale] if shop_settings.locales.include?(params[:locale])
    session[:currency] = params[:currency] if shop_settings.currencies.include?(params[:currency])

    redirect_back_or_to root_path
  end
end
