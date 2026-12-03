# Discount code entered by the customer in the cart.
#
# A coupon takes either a percentage or a fixed amount off the eligible items.
# Products that are already on sale are eligible only when the coupon says so
# (applies_to_sale_items), so discounts do not stack by accident.
class Coupon < ApplicationRecord
  include MoneyAttributes

  enum :kind, { percent: 0, fixed: 1 }

  # Fixed discount in the base currency, for forms.
  money_attribute :amount_off, allow_blank: true

  normalizes :code, with: ->(value) { value.strip.upcase }

  validates :code, presence: true, uniqueness: true,
                   format: { with: /\A[A-Z0-9_-]{3,30}\z/, allow_blank: true }
  validates :percent_off, numericality: { only_integer: true, in: 1..100 }, if: :percent?
  validates :amount_off_cents, numericality: { only_integer: true, greater_than: 0 }, if: :fixed?
  validate :valid_until_not_before_valid_from

  before_save :clear_unused_value

  # Looks a coupon up by what the customer typed. Returns nil for anything
  # that is not a usable coupon right now.
  def self.usable_by_code(code)
    coupon = find_by(code: code.to_s.strip.upcase)

    coupon if coupon&.usable?
  end

  def usable?(on = Date.current)
    active? && (valid_from.nil? || valid_from <= on) && (valid_until.nil? || valid_until >= on)
  end

  # Discount for the given lines, in cents of the given currency. A line is
  # anything with a product and a total_cents in that currency (a cart line
  # or an order item). The discount never exceeds the eligible amount.
  def discount_for(lines, currency)
    eligible = lines.reject { |line| line.product.on_sale? && !applies_to_sale_items? }.sum(&:total_cents)

    if percent?
      (eligible * percent_off / 100.0).round
    else
      [ currency.convert(amount_off_cents), eligible ].min
    end
  end

  # E.g. "10 %" or "20,00 €" (fixed discounts are defined in the base currency).
  def description
    percent? ? "#{percent_off} %" : Currency.base.format(amount_off_cents)
  end

  private
    def valid_until_not_before_valid_from
      return if valid_from.nil? || valid_until.nil? || valid_until >= valid_from

      errors.add(:valid_until, :greater_than_or_equal_to, count: I18n.l(valid_from))
    end

    def clear_unused_value
      percent? ? self.amount_off_cents = nil : self.percent_off = nil
    end
end
