module Admin
  class OrdersController < BaseController
    before_action :set_order, only: %i[show ship cancel]

    def index
      @orders = Order.order(created_at: :desc)
    end

    def show
    end

    def ship
      if @order.ship
        redirect_to admin_order_path(@order), notice: "Order was marked as shipped."
      else
        redirect_to admin_order_path(@order), alert: "Only a received order can be shipped."
      end
    end

    def cancel
      if @order.cancel
        redirect_to admin_order_path(@order), notice: "Order was cancelled and the stock was returned."
      else
        redirect_to admin_order_path(@order), alert: "Only a received order can be cancelled."
      end
    end

    private
      def set_order
        @order = Order.includes(:order_items).find_by!(token: params[:token])
      end
  end
end
