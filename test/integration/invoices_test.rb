require "test_helper"

class InvoicesTest < ActionDispatch::IntegrationTest
  setup do
    post cart_items_path, params: { product_id: products(:guitar).id, quantity: 2 }
    post coupon_path, params: { code: "WELCOME10" }
    post orders_path, params: { order: {
      customer_name: "Jana Nováková", email: "jana@example.com", street: "Hlavná 1", city: "Bratislava", postal_code: "811 01"
    } }
    @order = Order.last
    @order.ship
    @invoice = @order.invoice
  end

  test "an order that was not shipped yet has no documents" do
    post cart_items_path, params: { product_id: products(:guitar).id }
    post orders_path, params: { order: {
      customer_name: "Jana Nováková", email: "jana@example.com", street: "Hlavná 1", city: "Bratislava", postal_code: "811 01"
    } }

    get order_path(Order.last)

    assert_select "ul.documents", count: 0
  end

  test "order page links to the invoice" do
    get order_path(@order)

    assert_select "ul.documents a[href=?]", order_invoice_path(@order, @invoice), text: "Invoice #{@invoice.number}"
  end

  test "shows the invoice with supplier, customer, items and total" do
    get order_invoice_path(@order, @invoice)

    assert_response :success
    assert_select "h1", text: "Invoice #{@invoice.number}"
    assert_select "strong", text: "Music Store s.r.o."
    assert_select "strong", text: "Jana Nováková"
    assert_select "td", text: "Yamaha Pacifica 112V"
    assert_select "td", text: "558,00 €"
    assert_select "td", text: "-55,80 €"
    assert_select "th.invoice-total", text: "502,20 €"
    assert_equal "no-store", response.headers["Cache-Control"]
  end

  test "invoice is translated" do
    patch preferences_path, params: { locale: "sk" }

    get order_invoice_path(@order, @invoice)

    assert_select "h1", text: "Faktúra #{@invoice.number}"
    assert_select "h2", text: "Dodávateľ"
    assert_select "p", text: "Dodávateľ nie je platiteľ DPH."
  end

  test "is reachable only with the token of its own order" do
    get "/orders/#{@order.id}/invoices/#{@invoice.number}"
    assert_response :not_found

    cart = Cart.new({})
    cart.add(products(:guitar), 1)
    other = Order.place(cart: cart, attributes: {
      customer_name: "Peter Kováč", email: "peter@example.com", street: "Dlhá 2", city: "Košice", postal_code: "040 01"
    })
    other.ship

    get order_invoice_path(other, @invoice)
    assert_response :not_found

    get order_invoice_path(@order, "INV-0000-00000")
    assert_response :not_found
  end

  test "a returned order shows a credit note with negative amounts" do
    @order.transition_to(:delivered)
    @order.return
    credit_note = @order.invoices.find(&:credit_note?)

    get order_path(@order)
    assert_select "ul.documents a", text: "Credit note #{credit_note.number}"

    get order_invoice_path(@order, credit_note)
    assert_response :success
    assert_select "h1", text: "Credit note #{credit_note.number}"
    assert_select "p", text: "Credit note to invoice #{@invoice.number}."
    assert_select "td", text: "-558,00 €"
    assert_select "th.invoice-total", text: "-502,20 €"
  end

  test "shipping and returning in the back office issue the documents" do
    post cart_items_path, params: { product_id: products(:guitar).id }
    post orders_path, params: { order: {
      customer_name: "Jana Nováková", email: "jana@example.com", street: "Hlavná 1", city: "Bratislava", postal_code: "811 01"
    } }
    order = Order.last
    log_in_as_admin

    assert_difference -> { Invoice.invoice.count }, 1 do
      patch status_admin_order_path(order), params: { status: "shipped" }
    end
    patch status_admin_order_path(order), params: { status: "delivered" }

    assert_difference -> { Invoice.credit_note.count }, 1 do
      patch status_admin_order_path(order), params: { status: "returned" }
    end

    get admin_order_path(order)
    assert_select "ul.documents a", count: 2
    assert_select ".timeline li strong", text: "Returned"
  end
end
