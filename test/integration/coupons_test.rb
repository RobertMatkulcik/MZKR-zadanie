require "test_helper"

class CouponsTest < ActionDispatch::IntegrationTest
  setup do
    @order_params = {
      order: { customer_name: "Jana Nováková", email: "jana@example.com", street: "Hlavná 1", city: "Bratislava", postal_code: "811 01" }
    }
  end

  test "catalogue shows the sale price next to the crossed-out original" do
    get category_path(categories(:accessories))

    assert_select "td s.old-price", text: "99,00 €"
    assert_select "td strong.sale-price", text: "79,00 €"
  end

  test "applies a coupon in the cart and carries it to the order" do
    post cart_items_path, params: { product_id: products(:guitar).id, quantity: 2 }

    post coupon_path, params: { code: "welcome10" }
    assert_redirected_to cart_path
    follow_redirect!
    assert_select ".flash-notice", text: "Coupon WELCOME10 was applied."
    assert_select "tfoot td", text: "558,00 €"
    assert_select "tr.discount td", text: "Coupon WELCOME10 (10 %)"
    assert_select "tr.discount td", text: "−55,80 €"
    assert_select "tfoot th", text: "502,20 €"

    get new_order_path
    assert_select "tfoot th", text: "502,20 €"

    post orders_path, params: @order_params
    order = Order.last
    assert_equal "WELCOME10", order.coupon_code
    assert_equal 5580, order.discount_cents
    assert_equal 50220, order.total_cents

    follow_redirect!
    assert_select "tr.discount td", text: "Coupon WELCOME10"
    assert_select "tfoot th", text: "502,20 €"

    # The coupon does not stay in the session for the next purchase.
    post cart_items_path, params: { product_id: products(:guitar).id }
    get cart_path
    assert_select "tr.discount", count: 0
  end

  test "rejects unknown, expired, future and inactive codes with the same message" do
    post cart_items_path, params: { product_id: products(:guitar).id }

    [ "NOPE", "OLD15", "NEXT5", "OFF50", "" ].each do |code|
      post coupon_path, params: { code: code }
      follow_redirect!

      assert_select ".flash-alert", text: "This coupon code is not valid."
      assert_select "tr.discount", count: 0
    end
  end

  test "removes a coupon" do
    post cart_items_path, params: { product_id: products(:guitar).id }
    post coupon_path, params: { code: "WELCOME10" }

    delete coupon_path
    follow_redirect!

    assert_select "tr.discount", count: 0
    assert_select "tfoot th", text: "279,00 €"
  end

  test "a coupon that excludes sale items gives nothing for a cart of sale items" do
    post cart_items_path, params: { product_id: products(:tuner).id }
    post coupon_path, params: { code: "WELCOME10" }
    follow_redirect!

    assert_select "tr.discount td", text: "−0,00 €"
    assert_select ".coupon-box .hint", text: "It does not apply to any product in your cart."
    assert_select "tfoot th", text: "79,00 €"
  end

  test "a coupon that includes sale items discounts them too" do
    post cart_items_path, params: { product_id: products(:tuner).id }
    post coupon_path, params: { code: "MUSIC20" }
    follow_redirect!

    assert_select "tr.discount td", text: "−20,00 €"
    assert_select "tfoot th", text: "59,00 €"
  end

  test "fixed coupon is converted to the currency of the visitor" do
    patch preferences_path, params: { currency: "CZK" }
    post cart_items_path, params: { product_id: products(:guitar).id }
    post coupon_path, params: { code: "MUSIC20" }
    follow_redirect!

    assert_select "tr.discount td", text: "−504,00 Kč"
    assert_select "tfoot th", text: "6 526,80 Kč"

    post orders_path, params: @order_params
    order = Order.last
    assert_equal "CZK", order.currency
    assert_equal 50_400, order.discount_cents
    assert_equal 652_680, order.total_cents
  end

  test "a coupon deactivated after it was applied is dropped from the cart" do
    post cart_items_path, params: { product_id: products(:guitar).id }
    post coupon_path, params: { code: "WELCOME10" }
    coupons(:welcome).update!(active: false)

    get cart_path
    assert_select "tr.discount", count: 0
    assert_select "tfoot th", text: "279,00 €"

    post orders_path, params: @order_params
    assert_nil Order.last.coupon_code
    assert_equal 27900, Order.last.total_cents
  end

  test "the discount cannot be set through the order form" do
    post cart_items_path, params: { product_id: products(:guitar).id }

    post orders_path, params: { order: @order_params[:order].merge(discount_cents: 27000, coupon_code: "WELCOME10") }

    order = Order.last
    assert_nil order.coupon_code
    assert_equal 0, order.discount_cents
    assert_equal 27900, order.total_cents
  end
end
