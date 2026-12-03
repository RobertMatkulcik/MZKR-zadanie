class Order < ApplicationRecord
  has_secure_token :token

  # Present only for orders placed by a logged-in customer.
  belongs_to :customer, optional: true
  has_many :order_items, dependent: :destroy
  # Accounting documents are kept; an order that has them cannot be deleted.
  has_many :invoices, -> { order(:id) }, dependent: :restrict_with_error, inverse_of: :order

  # The numbers are stored in the database; new statuses get new numbers.
  enum :status, { received: 0, shipped: 1, cancelled: 2, paid: 3, processing: 4, delivered: 5, returned: 6 }

  # Allowed changes of status. An order only moves forward: it can skip
  # a step (cash on delivery is never "paid" before it ships), but it can
  # never go back.
  #
  # Until it is shipped an order can be cancelled. Once the goods are on
  # their way it can only be returned: not accepted on delivery, or sent back
  # by the customer within the withdrawal period.
  TRANSITIONS = {
    "received" => %w[paid processing shipped cancelled],
    "paid" => %w[processing shipped cancelled],
    "processing" => %w[shipped cancelled],
    "shipped" => %w[delivered returned],
    "delivered" => %w[returned],
    "cancelled" => [],
    "returned" => []
  }.freeze

  # Statutory period for withdrawing from a distance contract, counted from
  # the delivery.
  WITHDRAWAL_PERIOD = 14.days

  # Statuses in which the order still waits to be shipped.
  OPEN_STATUSES = %w[received paid processing].freeze

  has_many :status_changes, -> { chronological }, class_name: "OrderStatusChange",
                                                  dependent: :delete_all, inverse_of: :order

  scope :open, -> { where(status: OPEN_STATUSES) }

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
  validates :discount_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate :items_must_be_in_stock, on: :create
  validate :coupon_must_be_usable, on: :create, if: -> { coupon_code.present? }

  # The coupon being applied while the order is placed (see Order.place).
  attr_accessor :applied_coupon

  # Turns the cart into an order. Everything happens in a single transaction:
  # product rows are locked (SELECT ... FOR UPDATE), stock is verified against
  # fresh data, the order is saved and the stock is decreased. If anything
  # fails, nothing is written and the returned order carries the errors.
  def self.place(cart:, attributes:, customer: nil, currency: Currency.base, coupon: nil)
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
          unit_price_cents: currency.convert(product.current_price_cents),
          quantity: item.quantity
        )
      end

      # The coupon is read again inside the transaction: it is applied only
      # if it is still usable at the moment the order is placed.
      if coupon
        order.applied_coupon = Coupon.find_by(id: coupon.id)
        order.coupon_code = coupon.code
        order.discount_cents = order.applied_coupon&.usable? ? order.applied_coupon.discount_for(order.order_items, currency) : 0
      end

      order.total_cents = order.subtotal_cents - order.discount_cents

      raise ActiveRecord::Rollback unless order.save

      order.order_items.each do |item|
        item.product.update!(stock: item.product.stock - item.quantity)
      end

      order.status_changes.create!(to_status: order.status)
    end

    order
  end

  def next_statuses
    TRANSITIONS.fetch(status)
  end

  # Moves the order to another status and records the change in its timeline.
  # Returns false when the change is not allowed from the current status.
  # The row is locked, so two simultaneous changes cannot both succeed.
  def transition_to(new_status, by: nil)
    new_status = new_status.to_s

    with_lock do
      next false unless next_statuses.include?(new_status)

      previous = status
      apply_effects_of(new_status)
      # Only the status is written. Delivery details are not validated again:
      # an order placed under older rules must still be able to move on.
      update_columns(status: new_status, updated_at: Time.current)
      status_changes.create!(from_status: previous, to_status: new_status, admin_user: by)

      true
    end
  end

  def ship(by: nil)
    transition_to(:shipped, by: by)
  end

  # Cancels an order that has not been shipped yet and puts the ordered
  # quantities back in stock. No invoice exists at that point.
  def cancel(by: nil)
    transition_to(:cancelled, by: by)
  end

  # Takes back a shipped or delivered order: the goods return to stock and
  # the invoice is reversed with a credit note.
  def return(by: nil)
    transition_to(:returned, by: by)
  end

  # Last day on which the customer may withdraw from the contract; nil until
  # the order is delivered.
  def withdrawal_deadline
    delivered_at = status_changes.select(&:to_delivered?).last&.created_at

    (delivered_at + WITHDRAWAL_PERIOD).to_date if delivered_at
  end

  # The invoice issued when the order was shipped; nil before that.
  def invoice
    invoices.find(&:invoice?)
  end

  # Sum of the items before the coupon discount.
  def subtotal_cents
    order_items.sum(&:total_cents)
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
    # What a change of status brings with it besides the status itself.
    def apply_effects_of(new_status)
      case new_status
      when "shipped"
        # The invoice goes out with the goods.
        Invoice.issue_for(self)
      when "cancelled"
        restock_items
      when "returned"
        restock_items
        # The invoice is not deleted; a credit note reverses it.
        Invoice.issue_credit_note_for(self)
      end
    end

    # Products are locked in the same order as in Order.place (by id), so
    # a cancellation and a new order with the same products cannot deadlock.
    def restock_items
      quantities = order_items.to_h { |item| [ item.product_id, item.quantity ] }

      Product.where(id: quantities.keys).order(:id).lock.each do |product|
        product.update!(stock: product.stock + quantities.fetch(product.id))
      end
    end

    def coupon_must_be_usable
      errors.add(:base, :coupon_invalid, code: coupon_code) unless applied_coupon&.usable?
    end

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
