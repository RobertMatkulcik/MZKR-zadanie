module Admin
  class CouponsController < BaseController
    before_action :set_coupon, only: %i[edit update destroy]

    def index
      @coupons = Coupon.order(:code)
    end

    def new
      @coupon = Coupon.new
    end

    def create
      @coupon = Coupon.new(coupon_params)

      if @coupon.save
        redirect_to admin_coupons_path, notice: "Coupon was created."
      else
        render :new, status: :unprocessable_content
      end
    end

    def edit
    end

    def update
      if @coupon.update(coupon_params)
        redirect_to admin_coupons_path, notice: "Coupon was updated."
      else
        render :edit, status: :unprocessable_content
      end
    end

    # Orders keep their own copy of the code and the discount, so deleting
    # a coupon does not affect them.
    def destroy
      @coupon.destroy!

      redirect_to admin_coupons_path, notice: "Coupon was deleted."
    end

    private
      def set_coupon
        @coupon = Coupon.find(params[:id])
      end

      def coupon_params
        params.expect(coupon: %i[code kind percent_off amount_off valid_from valid_until applies_to_sale_items active])
      end
  end
end
