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

  test "formats the order number" do
    order = Order.new(id: 42)

    assert_equal "ORD-000042", order.number
  end
end
