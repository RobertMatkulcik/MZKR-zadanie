class OrdersController < ApplicationController
  before_action :require_items_in_cart, only: %i[new create]

  def new
    @order = Order.new
  end

  def create
    @order = Order.place(cart: current_cart, attributes: order_params)

    if @order.persisted?
      current_cart.clear
      redirect_to @order, notice: "Thank you, your order has been received."
    else
      render :new, status: :unprocessable_content
    end
  end

  # Orders are looked up by their random token, so a customer can only see
  # an order whose link they know.
  def show
    @order = Order.includes(:order_items).find_by!(token: params[:token])
  end

  private
    def order_params
      params.expect(order: %i[customer_name email phone street city postal_code note])
    end

    def require_items_in_cart
      redirect_to cart_path, alert: "Your cart is empty." if current_cart.items.empty?
    end
end
