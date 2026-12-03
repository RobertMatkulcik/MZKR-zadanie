require "test_helper"

class OrderTest < ActiveSupport::TestCase
  setup do
    @cart = Cart.new({})
    @attributes = {
      customer_name: "Jana Nováková",
      email: "jana@example.com",
      street: "Hlavná 1",
      city: "Bratislava",
      postal_code: "811 01"
    }
  end

  test "places an order from the cart" do
    @cart.add(products(:guitar), 2)
    @cart.add(products(:strings), 1)

    order = Order.place(cart: @cart, attributes: @attributes)

    assert order.persisted?
    assert order.received?
    assert order.token.present?
    assert_equal 2 * 27900 + 650, order.total_cents
    assert_equal 2, order.order_items.count
  end

  test "decreases the stock of ordered products" do
    @cart.add(products(:guitar), 2)

    Order.place(cart: @cart, attributes: @attributes)

    assert_equal 8, products(:guitar).reload.stock
  end

  test "keeps a snapshot of the product name and price" do
    @cart.add(products(:guitar), 1)
    order = Order.place(cart: @cart, attributes: @attributes)

    products(:guitar).update!(name: "Renamed", price_cents: 9900)

    item = order.order_items.first
    assert_equal "Yamaha Pacifica 112V", item.product_name
    assert_equal 27900, item.unit_price_cents
    assert_equal 27900, order.reload.total_cents
  end

  test "is rejected when the stock dropped below the cart quantity" do
    @cart.add(products(:strings), 2)
    products(:strings).update!(stock: 1)

    order = assert_no_difference -> { Order.count }, -> { OrderItem.count } do
      Order.place(cart: @cart, attributes: @attributes)
    end

    assert_not order.persisted?
    assert_includes order.errors[:base], "Only 1 pcs of Ernie Ball Regular Slinky are available."
    assert_equal 1, products(:strings).reload.stock
  end

  test "is rejected as a whole when one of the products is sold out" do
    @cart.add(products(:guitar), 1)
    @cart.add(products(:strings), 1)
    products(:strings).update!(stock: 0)

    order = Order.place(cart: @cart, attributes: @attributes)

    assert_not order.persisted?
    assert_includes order.errors[:base], "Ernie Ball Regular Slinky is sold out."
    assert_equal 10, products(:guitar).reload.stock
  end

  test "is rejected when the cart is empty" do
    order = Order.place(cart: @cart, attributes: @attributes)

    assert_not order.persisted?
    assert_includes order.errors[:order_items], "can't be empty"
  end

  test "requires delivery details and a valid e-mail" do
    @cart.add(products(:guitar), 1)

    order = Order.place(cart: @cart, attributes: { email: "not-an-email" })

    assert_not order.persisted?
    assert_includes order.errors[:customer_name], "can't be blank"
    assert_includes order.errors[:street], "can't be blank"
    assert_includes order.errors[:email], "is invalid"
    assert_equal 10, products(:guitar).reload.stock
  end

  test "normalizes delivery details" do
    @cart.add(products(:guitar), 1)

    order = Order.place(cart: @cart, attributes: @attributes.merge(
      customer_name: "  Jana   Nováková ",
      email: " Jana@Example.COM ",
      phone: "+421 900 123 456",
      postal_code: "81101",
      note: "   "
    ))

    assert order.persisted?
    assert_equal "Jana Nováková", order.customer_name
    assert_equal "jana@example.com", order.email
    assert_equal "+421900123456", order.phone
    assert_equal "811 01", order.postal_code
    assert_nil order.note
  end

  test "rejects whitespace-only required fields" do
    order = Order.new(@attributes.merge(customer_name: "   ", street: " ", city: "\t"))

    assert_not order.valid?
    assert_includes order.errors[:customer_name], "can't be blank"
    assert_includes order.errors[:street], "can't be blank"
    assert_includes order.errors[:city], "can't be blank"
  end

  test "rejects a malformed postal code" do
    [ "abc", "1234", "123456", "81 101x" ].each do |postal_code|
      order = Order.new(@attributes.merge(postal_code: postal_code))

      assert_not order.valid?
      assert_includes order.errors[:postal_code], "must have 5 digits, e.g. 811 01", postal_code
    end
  end

  test "rejects a malformed phone number but allows a blank one" do
    [ "abc", "123", "+421 900 abc 456" ].each do |phone|
      order = Order.new(@attributes.merge(phone: phone))

      assert_not order.valid?
      assert order.errors[:phone].any?, phone
    end

    order = Order.new(@attributes.merge(phone: ""))
    order.valid?
    assert_empty order.errors[:phone]
  end

  test "rejects a malformed e-mail" do
    [ "jana", "jana@", "@example.com", "jana example@x.sk" ].each do |email|
      order = Order.new(@attributes.merge(email: email))

      assert_not order.valid?
      assert_includes order.errors[:email], "is invalid", email
    end
  end

  test "limits the length of text fields" do
    order = Order.new(@attributes.merge(customer_name: "a" * 101, street: "a" * 101, city: "a" * 101, note: "a" * 1001))

    assert_not order.valid?
    %i[customer_name street city note].each do |attribute|
      assert order.errors[attribute].any?, attribute.to_s
    end
  end

  test "an ordered product cannot be deleted" do
    @cart.add(products(:guitar), 1)
    Order.place(cart: @cart, attributes: @attributes)

    assert_not products(:guitar).destroy
    assert Product.exists?(products(:guitar).id)
  end

  test "shipping is possible only once" do
    @cart.add(products(:guitar), 1)
    order = Order.place(cart: @cart, attributes: @attributes)

    assert order.ship
    assert order.reload.shipped?
    assert_not order.ship
    assert_not order.cancel
  end

  test "cancelling returns the items to stock" do
    @cart.add(products(:guitar), 3)
    order = Order.place(cart: @cart, attributes: @attributes)
    assert_equal 7, products(:guitar).reload.stock

    assert order.cancel

    assert order.reload.cancelled?
    assert_equal 10, products(:guitar).reload.stock
  end

  test "cancelling twice does not return the stock twice" do
    @cart.add(products(:guitar), 3)
    order = Order.place(cart: @cart, attributes: @attributes)

    order.cancel
    assert_not order.cancel

    assert_equal 10, products(:guitar).reload.stock
  end

  test "applies a coupon and stores the code and the discount" do
    @cart.add(products(:guitar), 1)
    @cart.add(products(:tuner), 1)

    order = Order.place(cart: @cart, attributes: @attributes, coupon: coupons(:welcome))

    assert order.persisted?
    assert_equal "WELCOME10", order.coupon_code
    assert_equal 27900 + 7900, order.subtotal_cents
    # 10 % of the guitar only; the tuner is on sale.
    assert_equal 2790, order.discount_cents
    assert_equal 33010, order.total_cents
  end

  test "an order uses the sale price of a product" do
    @cart.add(products(:tuner), 2)

    order = Order.place(cart: @cart, attributes: @attributes)

    assert_equal 7900, order.order_items.first.unit_price_cents
    assert_equal 15800, order.total_cents
  end

  test "is rejected when the coupon stopped being usable in the meantime" do
    @cart.add(products(:guitar), 1)
    coupon = coupons(:welcome)
    Coupon.find(coupon.id).update!(active: false)

    order = Order.place(cart: @cart, attributes: @attributes, coupon: coupon)

    assert_not order.persisted?
    assert_includes order.errors[:base], "Coupon WELCOME10 is no longer valid. Remove it from the cart to continue."
    assert_equal 10, products(:guitar).reload.stock
  end

  test "keeps the discount when the coupon is changed or deleted later" do
    @cart.add(products(:guitar), 1)
    order = Order.place(cart: @cart, attributes: @attributes, coupon: coupons(:welcome))

    coupons(:welcome).destroy!

    assert_equal "WELCOME10", order.reload.coupon_code
    assert_equal 2790, order.discount_cents
    assert_equal 25110, order.total_cents
  end

  test "a new order starts its timeline" do
    @cart.add(products(:guitar), 1)
    order = Order.place(cart: @cart, attributes: @attributes)

    change = order.status_changes.sole
    assert_nil change.from_status
    assert change.to_received?
    assert_nil change.admin_user
  end

  test "every change of status is recorded with who made it" do
    @cart.add(products(:guitar), 1)
    order = Order.place(cart: @cart, attributes: @attributes)

    assert order.transition_to(:paid, by: admin_users(:admin))
    assert order.transition_to(:shipped)

    assert_equal %w[received paid shipped], order.status_changes.reload.map(&:to_status)
    assert_equal [ nil, "received", "paid" ], order.status_changes.map(&:from_status)
    assert_equal admin_users(:admin), order.status_changes.second.admin_user
  end

  test "an order only moves forward" do
    @cart.add(products(:guitar), 1)
    order = Order.place(cart: @cart, attributes: @attributes)

    assert order.transition_to(:processing)
    assert_not order.transition_to(:paid)
    assert_not order.transition_to(:received)
    assert_not order.transition_to(:delivered)
    assert order.transition_to(:shipped)
    assert_not order.transition_to(:cancelled)
    assert order.transition_to(:delivered)
    assert_equal %w[returned], order.next_statuses
    assert_equal 4, order.status_changes.count
  end

  test "status can change even when delivery details no longer pass validation" do
    @cart.add(products(:guitar), 1)
    order = Order.place(cart: @cart, attributes: @attributes)
    order.update_columns(postal_code: "1", phone: "12")
    order.reload

    assert_not order.valid?
    assert order.transition_to(:paid)
    assert order.ship
    assert order.return
    assert order.reload.returned?
    assert_equal 10, products(:guitar).reload.stock
  end

  test "a rejected change leaves no trace" do
    @cart.add(products(:guitar), 1)
    order = Order.place(cart: @cart, attributes: @attributes)

    assert_no_difference -> { OrderStatusChange.count } do
      assert_not order.transition_to(:delivered)
      assert_not order.transition_to("nonsense")
    end
    assert order.reload.received?
  end

  test "a paid or processing order can still be cancelled and returns the stock" do
    @cart.add(products(:guitar), 3)
    order = Order.place(cart: @cart, attributes: @attributes)
    order.transition_to(:paid)
    order.transition_to(:processing)

    assert order.cancel

    assert_equal 10, products(:guitar).reload.stock
    assert_empty order.invoices
  end

  test "a shipped or delivered order can be returned but not cancelled" do
    @cart.add(products(:guitar), 3)
    order = Order.place(cart: @cart, attributes: @attributes)

    assert_not order.return
    order.ship
    assert_not order.cancel
    order.transition_to(:delivered)
    assert_equal 7, products(:guitar).reload.stock

    assert order.return

    assert order.reload.returned?
    assert_equal 10, products(:guitar).reload.stock
    assert_empty order.next_statuses
  end

  test "goods not accepted on delivery can be returned straight from shipped" do
    @cart.add(products(:guitar), 1)
    order = Order.place(cart: @cart, attributes: @attributes)
    order.ship

    assert order.return
    assert_equal 10, products(:guitar).reload.stock
  end

  test "withdrawal period runs for 14 days from delivery" do
    @cart.add(products(:guitar), 1)
    order = Order.place(cart: @cart, attributes: @attributes)
    order.ship
    assert_nil order.withdrawal_deadline

    travel_to Time.zone.local(2026, 12, 10, 9, 0) do
      order.transition_to(:delivered)
    end

    assert_equal Date.new(2026, 12, 24), order.status_changes.reload && order.withdrawal_deadline
  end

  test "formats the order number" do
    order = Order.new(id: 42)

    assert_equal "ORD-000042", order.number
  end
end
