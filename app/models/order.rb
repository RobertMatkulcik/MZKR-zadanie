class Order < ApplicationRecord
  has_secure_token :token

  # Present only for orders placed by a logged-in customer.
  belongs_to :customer, optional: true
  has_many :order_items, dependent: :destroy

  enum :status, { received: 0, shipped: 1, cancelled: 2 }

  # Accepts "81101" as well as "811 01"; stored in the latter form.
  POSTAL_CODE_FORMAT = /\A\d{3} \d{2}\z/
  # Optional leading "+", then 9-15 digits (spaces are removed on input).
  PHONE_FORMAT = /\A\+?\d{9,15}\z/

  normalizes :customer_name, :street, :city, with: ->(value) { value.squish }
  normalizes :email, with: ->(value) { value.strip.downcase }
  normalizes :phone, with: ->(value) { value.gsub(/[\s\-()\/]/, "").presence }
  normalizes :postal_code, with: ->(value) { value.gsub(/\s/, "").sub(/\A(\d{3})(\d{2})\z/, '\1 \2') }
  normalizes :note, with: ->(value) { value.strip.presence }

  validates :customer_name, presence: true, length: { minimum: 2, maximum: 100, allow_blank: true }
  validates :street, presence: true, length: { maximum: 100 }
  validates :city, presence: true, length: { maximum: 100 }
  validates :email, presence: true, length: { maximum: 254 },
                    format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }
  validates :postal_code, presence: true,
                          format: { with: POSTAL_CODE_FORMAT, message: :invalid_postal_code, allow_blank: true }
  validates :phone, format: { with: PHONE_FORMAT, message: :invalid_phone },
                    allow_nil: true
  validates :note, length: { maximum: 1000 }
  validates :total_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :order_items, presence: { message: :empty }
  validates :currency, inclusion: { in: ->(_) { Currency.settings.keys } }
  validate :items_must_be_in_stock, on: :create

  # Turns the cart into an order. Everything happens in a single transaction:
  # product rows are locked (SELECT ... FOR UPDATE), stock is verified against
  # fresh data, the order is saved and the stock is decreased. If anything
  # fails, nothing is written and the returned order carries the errors.
  def self.place(cart:, attributes:, customer: nil, currency: Currency.base)
    order = new(attributes)
    order.customer = customer
    order.currency = currency.code
    order.exchange_rate = currency.rate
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
          unit_price_cents: currency.convert(product.price_cents),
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

  def currency_object
    # Amounts on the order are final; only the unit and formatting are needed.
    Currency.find(currency) || Currency.base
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
          errors.add(:base, :insufficient_stock, count: item.product.stock, name: item.product_name)
        else
          errors.add(:base, :sold_out, name: item.product_name)
        end
      end
    end
end
