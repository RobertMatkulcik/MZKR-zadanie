module Admin
  class OrdersController < BaseController
    before_action :set_order, only: %i[show status]

    def index
      @orders = Order.order(created_at: :desc)
    end

    def show
    end

    # Moves the order to one of the statuses allowed from its current one.
    def status
      if @order.transition_to(params[:status], by: current_admin)
        redirect_to admin_order_path(@order), notice: "Order is now #{@order.status.humanize.downcase}."
      else
        redirect_to admin_order_path(@order), alert: "This change of status is not allowed."
      end
    end

    private
      def set_order
        @order = Order.includes(:order_items, status_changes: :admin_user).find_by!(token: params[:token])
      end
  end
end
