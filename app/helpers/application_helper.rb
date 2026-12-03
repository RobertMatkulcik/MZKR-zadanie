module ApplicationHelper
  # Formats a catalogue price (in EUR cents) in the visitor's currency.
  # With +quantity+ the converted unit price is multiplied, which is exactly
  # how an order computes its totals.
  def price(base_cents, quantity: 1)
    current_currency.format(current_currency.convert(base_cents) * quantity)
  end

  # Price of a product; a product on sale shows the original price crossed out.
  def product_price(product)
    return price(product.price_cents) unless product.on_sale?

    safe_join([
      tag.s(price(product.price_cents), class: "old-price"),
      tag.strong(price(product.sale_price_cents), class: "sale-price")
    ], " ")
  end

  # Formats an amount that is already in the visitor's currency.
  def money(cents)
    current_currency.format(cents)
  end

  # Formats an amount stored on an order, in the currency of that order.
  def order_price(order, cents)
    order.currency_object.format(cents)
  end
end
