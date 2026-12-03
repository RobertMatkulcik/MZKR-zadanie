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
      @auth = {
        "Authorization" => ActionController::HttpAuthentication::Basic.encode_credentials("admin", "admin")
      }
    end

    test "requires authentication" do
      get admin_orders_path
      assert_response :unauthorized

      patch cancel_admin_order_path(@order)
      assert_response :unauthorized
      assert @order.reload.received?
    end

    test "rejects wrong credentials" do
      get admin_orders_path, headers: {
        "Authorization" => ActionController::HttpAuthentication::Basic.encode_credentials("admin", "wrong")
      }

      assert_response :unauthorized
    end

    test "lists orders and shows a detail" do
      get admin_orders_path, headers: @auth
      assert_response :success
      assert_select "td", text: @order.number
      assert_select "td", text: "Jana Nováková"

      get admin_order_path(@order), headers: @auth
      assert_response :success
      assert_select "h1", text: "Order #{@order.number}"
    end

    test "marks an order as shipped" do
      patch ship_admin_order_path(@order), headers: @auth

      assert_redirected_to admin_order_path(@order)
      assert @order.reload.shipped?
    end

    test "cancels an order and returns the stock" do
      patch cancel_admin_order_path(@order), headers: @auth

      assert_redirected_to admin_order_path(@order)
      assert @order.reload.cancelled?
      assert_equal 10, products(:guitar).reload.stock
    end

    test "a shipped order cannot be cancelled" do
      @order.ship

      patch cancel_admin_order_path(@order), headers: @auth
      follow_redirect!(headers: @auth)

      assert_select ".flash-alert", text: "Only a received order can be cancelled."
      assert @order.reload.shipped?
    end
  end
end
