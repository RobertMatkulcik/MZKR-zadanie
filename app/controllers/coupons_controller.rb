# Applying a coupon to the cart and removing it.
class CouponsController < ApplicationController
  # Slows down guessing of coupon codes.
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to cart_path, alert: t("flash.too_many_attempts") }

  def create
    coupon = Coupon.usable_by_code(params[:code])

    if coupon
      session[:coupon_code] = coupon.code
      redirect_to cart_path, notice: t("flash.coupon_applied", code: coupon.code)
    else
      # The same answer for unknown, expired and inactive codes.
      redirect_to cart_path, alert: t("flash.coupon_invalid")
    end
  end

  def destroy
    session.delete(:coupon_code)

    redirect_to cart_path, notice: t("flash.coupon_removed")
  end
end
