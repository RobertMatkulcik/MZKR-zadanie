require "test_helper"

class CartFlowTest < ActionDispatch::IntegrationTest
  test "adds a product to the cart" do
    post cart_items_path, params: { product_id: products(:guitar).id, quantity: 2 }

    assert_redirected_to cart_path
    follow_redirect!
    assert_select "td", text: "Yamaha Pacifica 112V"
    assert_select "tfoot th", text: "558,00 €"
    assert_select "nav", text: /Cart \(2\)/
  end

  test "warns when more than the available stock is requested" do
    post cart_items_path, params: { product_id: products(:strings).id, quantity: 5 }

    follow_redirect!
    assert_select ".flash-alert", text: /Only 2 pcs/
    assert_select "nav", text: /Cart \(2\)/
  end

  test "updates the quantity and removes a product" do
    post cart_items_path, params: { product_id: products(:guitar).id }

    patch cart_item_path(products(:guitar)), params: { quantity: 4 }
    follow_redirect!
    assert_select "nav", text: /Cart \(4\)/

    delete cart_item_path(products(:guitar))
    follow_redirect!
    assert_select "p", text: "Your cart is empty."
  end

  test "responds with 404 when adding an unknown product" do
    post cart_items_path, params: { product_id: 0 }

    assert_response :not_found
  end
end
