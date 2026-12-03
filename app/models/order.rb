class Order < ApplicationRecord
  has_secure_token :token

  has_many :order_items, dependent: :destroy

  enum :status, { received: 0, shipped: 1, cancelled: 2 }

  validates :customer_name, :street, :city, :postal_code, presence: true
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }
  validates :order_items, presence: { message: "can't be empty" }
  validate :items_must_be_in_stock, on: :create

  # Turns the cart into an order. Everything happens in a single transaction:
  # products are locked, stock is verified against fresh data, the order is
  # saved and the stock is decreased. If anything fails, nothing is written
  # and the returned order carries the validation errors.
  def self.place(cart:, attributes:)
    order = new(attributes)

    transaction do
      cart.items.each do |item|
        product = Product.lock.find(item.product.id)

        order.order_items.build(
          product: product,
          product_name: product.name,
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
