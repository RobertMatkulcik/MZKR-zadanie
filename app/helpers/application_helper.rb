module ApplicationHelper
  # Formats an amount stored in cents, e.g. 1299 -> "12,99 €".
  def price(cents)
    number_to_currency(cents / 100.0, unit: "€", format: "%n %u", separator: ",", delimiter: " ")
  end
end
