class OrdersController < ApplicationController
  before_action :require_customer, only: :index
  before_action :require_items_in_cart, only: %i[new create]
  # Slows down scripts that would place orders in bulk to drain the stock.
  rate_limit to: 10, within: 10.minutes, only: :create,
             with: -> { redirect_to cart_path, alert: t("flash.too_many_orders") }

  # Order history of the logged-in customer.
  def index
    no_store
    @orders = current_customer.orders.order(created_at: :desc)
  end

  def new
    @order = Order.new(customer_name: current_customer&.name, email: current_customer&.email)
  end

  def create
    @order = Order.place(cart: current_cart, attributes: order_params, customer: current_customer, currency: current_currency, coupon: current_coupon)

    if @order.persisted?
      current_cart.clear
      session.delete(:coupon_code)
      redirect_to @order, notice: t("flash.order_received")
    else
      render :new, status: :unprocessable_content
    end
  end

  # Orders are looked up by their random token, so a customer can only see
  # an order whose link they know.
  def show
    # The page shows personal data: keep it out of caches and search engines.
    no_store
    response.headers["X-Robots-Tag"] = "noindex, nofollow"

    @order = Order.includes(:order_items, :status_changes).find_by!(token: params[:token])
  end

  private
    def order_params
      params.expect(order: %i[customer_name email phone street city postal_code note])
    end

    def require_items_in_cart
      redirect_to cart_path, alert: t("cart.empty") if current_cart.items.empty?
    end
end
