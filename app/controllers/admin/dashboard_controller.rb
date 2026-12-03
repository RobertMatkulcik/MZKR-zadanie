module Admin
  # Overview shown after login: what needs attention right now.
  class DashboardController < BaseController
    LOW_STOCK_THRESHOLD = 3
    RECENT_ORDERS = 5

    def show
      @orders_to_ship = Order.open.count
      @orders_today = Order.where(created_at: Time.current.all_day).count
      @orders_total = Order.count
      @customers_total = Customer.count

      # Revenue is kept per currency: orders store amounts in the currency
      # they were paid in and mixing them would require a conversion.
      @revenue = Order.where.not(status: %i[cancelled returned]).group(:currency).sum(:total_cents)

      @recent_orders = Order.order(created_at: :desc).limit(RECENT_ORDERS)
      @low_stock = Product.where(stock: ..LOW_STOCK_THRESHOLD).order(:stock, :brand, :name)
      @rates = ExchangeRate.order(:currency)
    end
  end
end
