require "test_helper"

module Admin
  class DashboardTest < ActionDispatch::IntegrationTest
    def place_order(product, quantity: 1, currency: Currency.base)
      cart = Cart.new({})
      cart.add(product, quantity)
      Order.place(cart: cart, currency: currency, attributes: {
        customer_name: "Jana Nováková", email: "jana@example.com", street: "Hlavná 1", city: "Bratislava", postal_code: "811 01"
      })
    end

    test "requires a logged-in administrator" do
      get admin_root_path

      assert_redirected_to new_admin_session_path
    end

    test "is shown right after login" do
      log_in_as_admin
      assert_redirected_to admin_root_path
      follow_redirect!

      assert_response :success
      assert_select "h1", "Dashboard"
    end

    test "works with an empty shop" do
      log_in_as_admin

      get admin_root_path

      assert_response :success
      assert_select ".tile-value", text: "0", minimum: 3
      assert_select "p", text: "No orders yet.", count: 2
    end

    test "summarises orders, revenue per currency and low stock" do
      shipped = place_order(products(:guitar), quantity: 2)
      shipped.ship
      place_order(products(:guitar), currency: Currency.find("CZK"))
      place_order(products(:strings)).cancel
      returned = place_order(products(:strings))
      returned.ship
      returned.return
      log_in_as_admin

      get admin_root_path

      assert_select "a.tile .tile-value", text: "1"
      assert_select ".tile", text: /4\s+Orders in total/
      # Cancelled and returned orders are not revenue; currencies are not mixed.
      assert_select "table.compact td", text: "558,00 €"
      assert_select "table.compact td", text: "7 030,80 Kč"
      assert_select "table.compact td", text: "6,50 €", count: 0
      assert_select "td a", text: shipped.number
      # Low stock: strings (2 pcs) and the sold out amp, but not the guitar.
      assert_select "td a", text: "Ernie Ball Regular Slinky"
      assert_select "td a", text: "Boss Katana 50"
      assert_select "td a", text: "Yamaha Pacifica 112V", count: 0
    end
  end
end
