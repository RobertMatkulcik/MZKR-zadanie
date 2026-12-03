require "test_helper"

class PreferencesTest < ActionDispatch::IntegrationTest
  setup do
    @order_params = {
      order: { customer_name: "Jana Nováková", email: "jana@example.com", street: "Hlavná 1", city: "Bratislava", postal_code: "811 01" }
    }
  end

  test "storefront is in English and euros by default" do
    get root_path

    assert_select "html[lang=en]"
    assert_select "h1", "All products"
    assert_select "td", text: "279,00 €"
  end

  test "switches the language" do
    patch preferences_path, params: { locale: "sk" }
    assert_redirected_to root_path
    follow_redirect!

    assert_select "html[lang=sk]"
    assert_select "h1", "Všetky produkty"
    assert_select "nav a", text: "Elektrické gitary"
    assert_select "td", text: /Vypredané/

    get product_path(products(:guitar))
    assert_select "p", text: "Všestranná elektrická gitara."
    assert_select ".parameters th", text: "Počet pražcov"
  end

  test "validation errors are translated" do
    patch preferences_path, params: { locale: "sk" }
    post cart_items_path, params: { product_id: products(:guitar).id }

    post orders_path, params: { order: { customer_name: "", email: "x", postal_code: "abc" } }

    assert_response :unprocessable_content
    assert_select "#error_explanation li", text: "Meno a priezvisko je povinná položka"
    assert_select "#error_explanation li", text: "PSČ musí mať 5 číslic, napr. 811 01"
  end

  test "switches the currency" do
    patch preferences_path, params: { currency: "CZK" }
    follow_redirect!

    assert_select "td", text: "7 030,80 Kč"
    assert_select "td", text: "279,00 €", count: 0
  end

  test "ignores unknown languages and currencies" do
    patch preferences_path, params: { locale: "xx", currency: "XXX" }
    follow_redirect!

    assert_select "html[lang=en]"
    assert_select "td", text: "279,00 €"
  end

  test "order keeps the currency and exchange rate it was placed in" do
    patch preferences_path, params: { currency: "CZK" }
    post cart_items_path, params: { product_id: products(:guitar).id, quantity: 2 }

    get cart_path
    assert_select "tfoot th", text: "14 061,60 Kč"

    post orders_path, params: @order_params
    order = Order.last

    assert_equal "CZK", order.currency
    assert_equal BigDecimal("25.2"), order.exchange_rate
    assert_equal 703_080, order.order_items.first.unit_price_cents
    assert_equal 1_406_160, order.total_cents

    # The order is shown in its own currency even after the visitor switches.
    patch preferences_path, params: { currency: "EUR" }
    get order_path(order)
    assert_select "tfoot th", text: "14 061,60 Kč"
  end

  test "product detail shows category parameters" do
    get product_path(products(:guitar))

    assert_select ".parameters th", text: "Number of frets"
    assert_select ".parameters td", text: "22"
    assert_select ".parameters td", text: "HSS"
  end
end
