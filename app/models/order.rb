class Order < ApplicationRecord
  has_secure_token :token

  has_many :order_items, dependent: :destroy

  enum :status, { received: 0, shipped: 1, cancelled: 2 }

  validates :customer_name, :street, :city, :postal_code, presence: true
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }
  validates :order_items, presence: { message: "can't be empty" }
  validate :items_must_be_in_stock, on: :create

  # Turns the cart into an order. Everything happens in a single transaction:
  # product rows are locked (SELECT ... FOR UPDATE), stock is verified against
  # fresh data, the order is saved and the stock is decreased. If anything
  # fails, nothing is written and the returned order carries the errors.
  def self.place(cart:, attributes:)
    order = new(attributes)
    items = cart.items

    transaction do
      # Rows are always locked in the same order (by id), so two concurrent
      # orders containing the same products cannot deadlock each other.
      products = Product.where(id: items.map { |item| item.product.id }).order(:id).lock.index_by(&:id)

      items.each do |item|
        product = products[item.product.id]
        next if product.nil?

        order.order_items.build(
          product: product,
          product_name: product.full_name,
          unit_price_cents: product.price_cents,
          quantity: item.quantity
        )
      end

      order.total_cents = order.order_items.sum(&:total_cents)

      raise ActiveRecord::Rollback unless order.save

      order.order_items.each do |item|
        item.product.update!(stock: item.product.stock - item.quantity)
      end
    end

    order
  end

  # Returns false when the order is not waiting for shipment any more.
  def ship
    with_lock do
      next false unless received?

      shipped!
    end
  end

  # Cancels the order and puts the ordered quantities back in stock.
  def cancel
    with_lock do
      next false unless received?

      order_items.each do |item|
        product = item.product.lock!
        product.update!(stock: product.stock + item.quantity)
      end

      cancelled!
    end
  end

  def to_param
    token
  end

  # Human-friendly order number shown to the customer.
  def number
    format("ORD-%06d", id)
  end

  private
    def items_must_be_in_stock
      order_items.each do |item|
        next if item.product.nil? || item.quantity.to_i <= item.product.stock

        if item.product.in_stock?
          errors.add(:base, "Only #{item.product.stock} pcs of #{item.product_name} are available.")
        else
          errors.add(:base, "#{item.product_name} is sold out.")
        end
      end
    end
end
