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

      patch status_admin_order_path(@order), params: { status: "cancelled" }
      assert_redirected_to new_admin_session_path
      assert @order.reload.received?
    end

    test "a logged-in customer has no access" do
      log_in_as customers(:jana)

      get admin_orders_path
      assert_redirected_to new_admin_session_path

      patch status_admin_order_path(@order), params: { status: "cancelled" }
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

      patch status_admin_order_path(@order), params: { status: "shipped" }

      assert_redirected_to admin_order_path(@order)
      assert @order.reload.shipped?
    end

    test "cancels an order and returns the stock" do
      log_in_as_admin

      patch status_admin_order_path(@order), params: { status: "cancelled" }

      assert_redirected_to admin_order_path(@order)
      assert @order.reload.cancelled?
      assert_equal 10, products(:guitar).reload.stock
    end

    test "a shipped order cannot be cancelled" do
      log_in_as_admin
      @order.ship

      patch status_admin_order_path(@order), params: { status: "cancelled" }
      follow_redirect!

      assert_select ".flash-alert", text: "This change of status is not allowed."
      assert @order.reload.shipped?
    end

    test "walks an order through its statuses and shows the timeline" do
      log_in_as_admin

      get admin_order_path(@order)
      assert_select "button", text: "Mark as paid"
      assert_select "button", text: "Mark as processing"
      assert_select "button", text: "Mark as shipped"
      assert_select "button", text: "Mark as cancelled"
      assert_select "button", text: "Mark as delivered", count: 0

      %w[paid processing shipped delivered].each do |status|
        patch status_admin_order_path(@order), params: { status: status }
        assert_redirected_to admin_order_path(@order)
        assert_equal status, @order.reload.status
      end

      get admin_order_path(@order)
      assert_select ".timeline li", count: 5
      assert_select ".timeline li strong", text: "Received"
      assert_select ".timeline li strong", text: "Delivered"
      assert_select ".timeline li .hint", text: "Administrator", count: 4
      assert_select "button", text: /Mark as/, count: 1
      assert_select "button", text: "Mark as returned"
      assert_select "li", text: /The customer can withdraw from the contract until/
    end

    test "rejects unknown statuses and steps backwards" do
      log_in_as_admin
      @order.ship

      [ "received", "paid", "cancelled", "nonsense", "" ].each do |status|
        patch status_admin_order_path(@order), params: { status: status }
        follow_redirect!

        assert_select ".flash-alert", text: "This change of status is not allowed."
        assert @order.reload.shipped?
      end
    end
  end
end
