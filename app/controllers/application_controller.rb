class ApplicationController < ActionController::Base
  include Authentication
  include Preferences

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  helper_method :current_cart, :current_coupon, :cart_summary

  private
    # The coupon applied to the cart. A coupon that stopped being usable in
    # the meantime (expired, deactivated, deleted) is dropped.
    def current_coupon
      return @current_coupon if defined?(@current_coupon)

      @current_coupon = Coupon.usable_by_code(session[:coupon_code]) if session[:coupon_code]
      session.delete(:coupon_code) if @current_coupon.nil?
      @current_coupon
    end

    def cart_summary
      @cart_summary ||= CartSummary.new(cart: current_cart, currency: current_currency, coupon: current_coupon)
    end

    def current_cart
      @current_cart ||= Cart.new(session[:cart] ||= {})
    end
end
