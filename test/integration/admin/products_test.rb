require "test_helper"

module Admin
  class ProductsTest < ActionDispatch::IntegrationTest
    setup do
      @params = { product: {
        category_id: categories(:guitars).id, brand: "Fender", name: "Player Telecaster",
        description_en: "Classic single-cut guitar.", description_sk: "Klasická gitara.", price: "749,90", stock: 3
      } }
    end

    test "requires a logged-in administrator" do
      get admin_products_path
      assert_redirected_to new_admin_session_path

      assert_no_difference -> { Product.count } do
        post admin_products_path, params: @params
      end
      assert_redirected_to new_admin_session_path

      log_in_as customers(:jana)
      patch admin_product_path(products(:guitar)), params: { product: { price: "1" } }
      assert_redirected_to new_admin_session_path
      assert_equal 27900, products(:guitar).reload.price_cents
    end

    test "lists products" do
      log_in_as_admin

      get admin_products_path

      assert_response :success
      assert_select "td", text: "Yamaha Pacifica 112V"
      assert_select "td", text: "279,00 €"
    end

    test "creates a product and offers its parameters" do
      log_in_as_admin
      get new_admin_product_path
      assert_response :success

      assert_difference -> { Product.count }, 1 do
        post admin_products_path, params: @params
      end

      product = Product.find_by!(name: "Player Telecaster")
      assert_equal 74990, product.price_cents
      assert_equal "Klasická gitara.", product.description_sk
      assert_redirected_to edit_admin_product_path(product)
      follow_redirect!
      assert_select "label", text: "Number of frets"
      assert_select "label", text: "Pickup configuration"

      get product_path(product)
      assert_select "h1", "Fender Player Telecaster"
    end

    test "shows validation errors" do
      log_in_as_admin

      assert_no_difference -> { Product.count } do
        post admin_products_path, params: { product: { name: "", price: "abc", stock: -1 } }
      end

      assert_response :unprocessable_content
      assert_select "#error_explanation li", text: "Name can't be blank"
      assert_select "#error_explanation li", text: "Price is invalid"
      assert_select "#error_explanation li", text: "Category must exist"
      assert_select "input[name='product[price]'][value='abc']"
    end

    test "updates a product including parameter values" do
      log_in_as_admin
      get edit_admin_product_path(products(:guitar))
      assert_select "input[name='product[price]'][value='279.00']"
      assert_select "input[name='product[parameter_values][#{category_parameters(:frets).id}]'][value='22']"

      patch admin_product_path(products(:guitar)), params: { product: {
        price: "299", stock: 4,
        parameter_values: { category_parameters(:frets).id => "24", category_parameters(:pickups).id => "" }
      } }

      assert_redirected_to admin_products_path
      product = products(:guitar).reload
      assert_equal 29900, product.price_cents
      assert_equal 4, product.stock
      assert_equal [ [ "Number of frets", "24" ] ], product.parameter_list.map { |parameter, value| [ parameter.name, value ] }
    end

    test "ignores values for parameters of another category" do
      log_in_as_admin

      patch admin_product_path(products(:guitar)), params: { product: {
        parameter_values: { category_parameters(:pieces).id => "99" }
      } }

      assert_not ProductParameter.exists?(product: products(:guitar), category_parameter: category_parameters(:pieces))
    end

    test "moving a product to another category drops its old parameter values" do
      log_in_as_admin

      patch admin_product_path(products(:guitar)), params: { product: { category_id: categories(:accessories).id } }

      assert_empty products(:guitar).reload.product_parameters
    end

    test "deletes a product that was never ordered" do
      log_in_as_admin

      assert_difference -> { Product.count }, -1 do
        delete admin_product_path(products(:amp))
      end
      assert_redirected_to admin_products_path
    end

    test "does not delete an ordered product" do
      cart = Cart.new({})
      cart.add(products(:guitar), 1)
      Order.place(cart: cart, attributes: {
        customer_name: "Jana Nováková", email: "jana@example.com", street: "Hlavná 1", city: "Bratislava", postal_code: "811 01"
      })
      log_in_as_admin

      assert_no_difference -> { Product.count } do
        delete admin_product_path(products(:guitar))
      end
      follow_redirect!
      assert_select ".flash-alert", text: "A product that has been ordered cannot be deleted."
    end
  end
end
