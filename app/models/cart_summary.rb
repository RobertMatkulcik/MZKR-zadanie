# Prices of the cart in the visitor's currency: lines, subtotal, coupon
# discount and total. Unit prices are converted and rounded first and then
# multiplied by quantity - exactly what Order.place does - so the amounts the
# customer sees in the cart are the amounts of the resulting order.
class CartSummary
  Line = Data.define(:product, :quantity, :unit_cents) do
    def total_cents
      unit_cents * quantity
    end
  end

  attr_reader :currency, :coupon

  def initialize(cart:, currency:, coupon: nil)
    @cart = cart
    @currency = currency
    @coupon = coupon
  end

  def lines
    @lines ||= @cart.items.map do |item|
      Line.new(product: item.product, quantity: item.quantity,
               unit_cents: currency.convert(item.product.current_price_cents))
    end
  end

  def subtotal_cents
    lines.sum(&:total_cents)
  end

  def discount_cents
    coupon ? coupon.discount_for(lines, currency) : 0
  end

  def total_cents
    subtotal_cents - discount_cents
  end
end
