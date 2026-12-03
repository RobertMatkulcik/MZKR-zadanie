module ApplicationHelper
  # Formats a catalogue price (in EUR cents) in the visitor's currency.
  # With +quantity+ the converted unit price is multiplied, which is exactly
  # how an order computes its totals.
  def price(base_cents, quantity: 1)
    current_currency.format(current_currency.convert(base_cents) * quantity)
  end

  def cart_total(cart)
    current_currency.format(cart.total_cents_in(current_currency))
  end

  # Formats an amount stored on an order, in the currency of that order.
  def order_price(order, cents)
    order.currency_object.format(cents)
  end
end
