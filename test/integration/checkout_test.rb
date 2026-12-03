require "test_helper"

class CheckoutTest < ActionDispatch::IntegrationTest
  setup do
    @order_params = {
      order: {
        customer_name: "Jana Nováková",
        email: "jana@example.com",
        street: "Hlavná 1",
        city: "Bratislava",
        postal_code: "811 01",
        note: "Please ring twice."
      }
    }
  end

  test "customer picks a product and orders it" do
    get root_path
    assert_select "td", text: "Yamaha Pacifica 112V"

    post cart_items_path, params: { product_id: products(:guitar).id, quantity: 2 }
    follow_redirect!
    assert_select "a", text: "Proceed to checkout"

    get new_order_path
    assert_response :success
    assert_select "tfoot th", text: "558,00 €"

    assert_difference -> { Order.count } => 1, -> { OrderItem.count } => 1 do
      post orders_path, params: @order_params
    end

    order = Order.last
    assert_redirected_to order_path(order)
    follow_redirect!
    assert_select "h1", text: "Order #{order.number}"
    assert_select "td", text: "Yamaha Pacifica 112V"
    assert_select "tfoot th", text: "558,00 €"

    assert_equal 8, products(:guitar).reload.stock

    get cart_path
    assert_select "p", text: "Your cart is empty."
  end

  test "guest order is not linked to any account" do
    post cart_items_path, params: { product_id: products(:guitar).id }
    post orders_path, params: @order_params

    assert_nil Order.last.customer
  end

  test "logged-in customer gets the form prefilled and the order in their history" do
    log_in_as customers(:peter)
    post cart_items_path, params: { product_id: products(:guitar).id }

    get new_order_path
    assert_select "input[name='order[customer_name]'][value='Peter Kováč']"
    assert_select "input[name='order[email]'][value='peter@example.com']"

    post orders_path, params: @order_params
    order = Order.last
    assert_equal customers(:peter), order.customer

    get orders_path
    assert_response :success
    assert_select "td", text: order.number
  end

  test "order history shows only the customer's own orders" do
    log_in_as customers(:peter)
    post cart_items_path, params: { product_id: products(:guitar).id }
    post orders_path, params: @order_params
    order = Order.last
    delete session_path

    log_in_as customers(:jana)
    get orders_path

    assert_response :success
    assert_select "td", text: order.number, count: 0
    assert_select "p", text: "You have not placed any orders yet."
  end

  test "order history requires login" do
    get orders_path

    assert_redirected_to new_session_path
  end

  test "the owner of an order cannot be set through the form" do
    post cart_items_path, params: { product_id: products(:guitar).id }

    post orders_path, params: { order: @order_params[:order].merge(customer_id: customers(:jana).id, status: "shipped", total_cents: 1) }

    order = Order.last
    assert_nil order.customer
    assert order.received?
    assert_equal 27900, order.total_cents
  end

  test "checkout is not available with an empty cart" do
    get new_order_path
    assert_redirected_to cart_path

    assert_no_difference -> { Order.count } do
      post orders_path, params: @order_params
    end
    assert_redirected_to cart_path
  end

  test "invalid delivery details re-render the form and keep the cart" do
    post cart_items_path, params: { product_id: products(:guitar).id }

    assert_no_difference -> { Order.count } do
      post orders_path, params: { order: { customer_name: "", email: "nope" } }
    end

    assert_response :unprocessable_content
    assert_select "#error_explanation li", text: "Customer name can't be blank"
    assert_select "#error_explanation li", text: "Email is invalid"

    get cart_path
    assert_select "td", text: "Yamaha Pacifica 112V"
  end

  test "server validates the format of delivery details" do
    post cart_items_path, params: { product_id: products(:guitar).id }

    assert_no_difference -> { Order.count } do
      post orders_path, params: { order: @order_params[:order].merge(postal_code: "abc", phone: "12") }
    end

    assert_response :unprocessable_content
    assert_select "#error_explanation li", text: "Postal code must have 5 digits, e.g. 811 01"
    assert_select "#error_explanation li", text: /Phone must be a valid phone number/
    assert_select "input[name='order[customer_name]'][value='Jana Nováková']"
    assert_equal 10, products(:guitar).reload.stock
  end

  test "order is refused when the product sold out in the meantime" do
    post cart_items_path, params: { product_id: products(:strings).id, quantity: 2 }
    products(:strings).update!(stock: 0)

    assert_no_difference -> { Order.count } do
      post orders_path, params: @order_params
    end

    assert_response :unprocessable_content
    assert_select "#error_explanation li", text: "Ernie Ball Regular Slinky is sold out."
  end

  test "order detail is reachable only through its token" do
    post cart_items_path, params: { product_id: products(:guitar).id }
    post orders_path, params: @order_params
    order = Order.last

    get "/orders/#{order.id}"
    assert_response :not_found

    get "/orders/#{order.token}"
    assert_response :success
  end

  test "order page is kept out of caches and search engines" do
    post cart_items_path, params: { product_id: products(:guitar).id }
    post orders_path, params: @order_params

    get order_path(Order.last)

    assert_equal "no-store", response.headers["Cache-Control"]
    assert_equal "noindex, nofollow", response.headers["X-Robots-Tag"]
  end

  test "responses carry a strict content security policy" do
    get root_path

    policy = response.headers["Content-Security-Policy"]
    assert_includes policy, "default-src 'self'"
    assert_includes policy, "script-src 'none'"
    assert_includes policy, "frame-ancestors 'none'"
  end

  test "customer sees the history of the order" do
    post cart_items_path, params: { product_id: products(:guitar).id }
    post orders_path, params: @order_params
    order = Order.last
    order.transition_to(:paid, by: admin_users(:admin))
    order.transition_to(:shipped)

    get order_path(order)

    assert_select ".timeline li", count: 3
    assert_select ".timeline li strong", text: "Paid"
    assert_select ".timeline li strong", text: "Shipped"
    # Names of administrators are not shown to customers.
    assert_select ".timeline .hint", count: 0
  end

  test "missing order parameters respond with 400" do
    post cart_items_path, params: { product_id: products(:guitar).id }

    post orders_path, params: {}

    assert_response :bad_request
  end
end
