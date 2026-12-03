require "test_helper"

class InvoiceTest < ActiveSupport::TestCase
  ATTRIBUTES = {
    customer_name: "Jana Nováková", email: "jana@example.com", street: "Hlavná 1", city: "Bratislava", postal_code: "811 01"
  }.freeze

  def place_order(product = products(:guitar), quantity: 1, **options)
    cart = Cart.new({})
    cart.add(product, quantity)
    Order.place(cart: cart, attributes: ATTRIBUTES, **options)
  end

  test "an invoice is issued together with the order" do
    order = place_order(quantity: 2)

    invoice = order.invoice
    assert invoice.invoice?
    assert_equal "INV-#{Date.current.year}-00001", invoice.number
    assert_equal 55_800, invoice.total_cents
    assert_equal "EUR", invoice.currency
    assert_equal Date.current, invoice.issued_on
    assert_equal Date.current + 14.days, invoice.due_on
    assert_equal "Music Store s.r.o.", invoice.supplier["name"]
  end

  test "invoice numbers follow each other" do
    numbers = Array.new(3) { place_order.invoice.number }

    year = Date.current.year
    assert_equal [ "INV-#{year}-00001", "INV-#{year}-00002", "INV-#{year}-00003" ], numbers
  end

  test "a rejected order does not use up an invoice number" do
    place_order
    rejected = place_order(products(:strings), quantity: 2).tap { products(:strings).update!(stock: 0) }
    assert rejected.persisted?

    failed = place_order(products(:strings))
    assert_not failed.persisted?

    assert_equal "INV-#{Date.current.year}-00003", place_order.invoice.number
    assert_equal 3, Invoice.count
  end

  test "numbering starts again in a new year" do
    place_order

    travel_to Date.new(Date.current.year + 1, 1, 2) do
      assert_equal "INV-#{Date.current.year}-00001", place_order.invoice.number
    end
  end

  test "the invoice is in the currency of the order and includes the coupon" do
    order = place_order(currency: Currency.find("CZK"), coupon: coupons(:welcome))

    assert_equal "CZK", order.invoice.currency
    assert_equal order.total_cents, order.invoice.total_cents
    assert_equal 703_080 - 70_308, order.invoice.total_cents
  end

  test "cancelling an order issues a credit note that reverses the invoice" do
    order = place_order(quantity: 2)

    assert_difference -> { Invoice.count }, 1 do
      order.cancel
    end

    credit_note = order.invoices.find(&:credit_note?)
    assert_equal "CN-#{Date.current.year}-00001", credit_note.number
    assert_equal(-55_800, credit_note.total_cents)
    assert_equal order.invoice, credit_note.corrected_invoice
    assert_nil credit_note.due_on
    assert_equal 0, order.invoices.sum(&:total_cents)
  end

  test "only one credit note is issued per invoice" do
    order = place_order
    order.cancel

    assert_not order.reload.cancel
    assert_nil Invoice.issue_credit_note_for(order)
    assert_equal 2, order.invoices.count
  end

  test "shipping an order issues no further document" do
    order = place_order

    assert_no_difference -> { Invoice.count } do
      order.ship
    end
  end

  test "the invoice keeps the supplier details it was issued with" do
    invoice = place_order.invoice
    original = Rails.application.config_for(:shop)

    assert_equal original[:company_id], invoice.reload.supplier["company_id"]
    assert_not invoice.supplier.key?("payment_days")
  end

  test "an order with documents cannot be deleted" do
    order = place_order

    assert_not order.destroy
    assert Order.exists?(order.id)
  end
end
