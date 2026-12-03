require "test_helper"

module Admin
  class CouponsTest < ActionDispatch::IntegrationTest
    test "requires a logged-in administrator" do
      get admin_coupons_path
      assert_redirected_to new_admin_session_path

      assert_no_difference -> { Coupon.count } do
        post admin_coupons_path, params: { coupon: { code: "FREE", kind: "percent", percent_off: 100 } }
      end

      log_in_as customers(:jana)
      delete admin_coupon_path(coupons(:welcome))
      assert_redirected_to new_admin_session_path
      assert Coupon.exists?(coupons(:welcome).id)
    end

    test "lists coupons with their state" do
      log_in_as_admin

      get admin_coupons_path

      assert_response :success
      assert_select "td", text: "WELCOME10"
      assert_select "td", text: "10 %"
      assert_select "td", text: "20,00 €"
      assert_select "td", text: "Usable"
      assert_select "td", text: "Expired"
      assert_select "td", text: "Not yet valid"
      assert_select "td", text: "Inactive"
    end

    test "creates a percentage coupon with a validity period" do
      log_in_as_admin
      get new_admin_coupon_path
      assert_response :success

      assert_difference -> { Coupon.count }, 1 do
        post admin_coupons_path, params: { coupon: {
          code: "xmas25", kind: "percent", percent_off: 25, valid_from: "2026-12-01", valid_until: "2026-12-24",
          applies_to_sale_items: "0", active: "1"
        } }
      end

      assert_redirected_to admin_coupons_path
      coupon = Coupon.find_by!(code: "XMAS25")
      assert coupon.percent?
      assert_equal 25, coupon.percent_off
      assert_equal Date.new(2026, 12, 24), coupon.valid_until
      assert_not coupon.applies_to_sale_items?
    end

    test "creates a fixed amount coupon" do
      log_in_as_admin

      post admin_coupons_path, params: { coupon: { code: "FIVER", kind: "fixed", amount_off: "5,50", applies_to_sale_items: "1", active: "1" } }

      coupon = Coupon.find_by!(code: "FIVER")
      assert coupon.fixed?
      assert_equal 550, coupon.amount_off_cents
      assert coupon.applies_to_sale_items?
    end

    test "shows validation errors" do
      log_in_as_admin

      assert_no_difference -> { Coupon.count } do
        post admin_coupons_path, params: { coupon: {
          code: "welcome10", kind: "percent", percent_off: 150, valid_from: "2026-12-10", valid_until: "2026-12-01"
        } }
      end

      assert_response :unprocessable_content
      assert_select "#error_explanation li", text: "Code has already been taken"
      assert_select "#error_explanation li", text: /Percent off must be/
      assert_select "#error_explanation li", text: /Valid until must be/
    end

    test "updates and deactivates a coupon" do
      log_in_as_admin
      get edit_admin_coupon_path(coupons(:welcome))
      assert_response :success

      patch admin_coupon_path(coupons(:welcome)), params: { coupon: { percent_off: 20, active: "0" } }

      assert_redirected_to admin_coupons_path
      assert_equal 20, coupons(:welcome).reload.percent_off
      assert_not coupons(:welcome).usable?
    end

    test "deletes a coupon" do
      log_in_as_admin

      assert_difference -> { Coupon.count }, -1 do
        delete admin_coupon_path(coupons(:expired))
      end
      assert_redirected_to admin_coupons_path
    end

    test "sets and removes the sale price of a product" do
      log_in_as_admin

      patch admin_product_path(products(:guitar)), params: { product: { sale_price: "249,00" } }
      assert_equal 24900, products(:guitar).reload.sale_price_cents

      patch admin_product_path(products(:guitar)), params: { product: { sale_price: "300" } }
      assert_response :unprocessable_content
      assert_select "#error_explanation li", text: /Sale price must be less than/
      assert_equal 24900, products(:guitar).reload.sale_price_cents

      patch admin_product_path(products(:guitar)), params: { product: { sale_price: "" } }
      assert_nil products(:guitar).reload.sale_price_cents
    end
  end
end
