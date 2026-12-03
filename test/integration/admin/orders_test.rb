require "test_helper"

module Admin
  class OrdersTest < ActionDispatch::IntegrationTest
    setup do
      cart = Cart.new({})
      cart.add(products(:guitar), 2)
      @order = Order.place(cart: cart, attributes: {
        customer_name: "Jana Nováková",
        email: "jana@example.com",
        street: "Hlavná 1",
        city: "Bratislava",
        postal_code: "811 01"
      })
    end

    test "requires a logged-in administrator" do
      get admin_orders_path
      assert_redirected_to new_admin_session_path

      get admin_order_path(@order)
      assert_redirected_to new_admin_session_path

      patch cancel_admin_order_path(@order)
      assert_redirected_to new_admin_session_path
      assert @order.reload.received?
    end

    test "a logged-in customer has no access" do
      log_in_as customers(:jana)

      get admin_orders_path
      assert_redirected_to new_admin_session_path

      patch cancel_admin_order_path(@order)
      assert_redirected_to new_admin_session_path
      assert @order.reload.received?
    end

    test "pages are not cacheable" do
      log_in_as_admin

      get admin_orders_path

      assert_equal "no-store", response.headers["Cache-Control"]
    end

    test "lists orders and shows a detail" do
      log_in_as_admin

      get admin_orders_path
      assert_response :success
      assert_select "td", text: @order.number
      assert_select "td", text: "Jana Nováková"

      get admin_order_path(@order)
      assert_response :success
      assert_select "h1", text: "Order #{@order.number}"
    end

    test "marks an order as shipped" do
      log_in_as_admin

      patch ship_admin_order_path(@order)

      assert_redirected_to admin_order_path(@order)
      assert @order.reload.shipped?
    end

    test "cancels an order and returns the stock" do
      log_in_as_admin

      patch cancel_admin_order_path(@order)

      assert_redirected_to admin_order_path(@order)
      assert @order.reload.cancelled?
      assert_equal 10, products(:guitar).reload.stock
    end

    test "a shipped order cannot be cancelled" do
      log_in_as_admin
      @order.ship

      patch cancel_admin_order_path(@order)
      follow_redirect!

      assert_select ".flash-alert", text: "Only a received order can be cancelled."
      assert @order.reload.shipped?
    end
  end
end
