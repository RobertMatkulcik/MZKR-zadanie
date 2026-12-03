require "test_helper"

module Admin
  class ExchangeRatesTest < ActionDispatch::IntegrationTest
    test "requires a logged-in administrator" do
      get admin_exchange_rates_path
      assert_redirected_to new_admin_session_path

      patch admin_exchange_rate_path("CZK"), params: { rate: "1" }
      assert_redirected_to new_admin_session_path
      assert_equal 0, ExchangeRate.count
    end

    test "shows the configured rate before the first download" do
      log_in_as_admin

      get admin_exchange_rates_path

      assert_response :success
      assert_select "td", text: "CZK"
      assert_select "td", text: "25.2"
      assert_select "td", text: "configuration (no download yet)"
    end

    test "sets a rate manually and the storefront uses it" do
      log_in_as_admin

      patch admin_exchange_rate_path("CZK"), params: { rate: "26,5" }
      assert_redirected_to admin_exchange_rates_path
      follow_redirect!
      assert_select "td", text: "manual"
      assert_select "button", text: "Back to automatic"

      patch preferences_path, params: { currency: "CZK" }
      get root_path
      assert_select "td", text: "7 393,50 Kč"
    end

    test "rejects an invalid manual rate" do
      log_in_as_admin

      patch admin_exchange_rate_path("CZK"), params: { rate: "-5" }
      follow_redirect!

      assert_select ".flash-alert", text: "The rate must be a positive number, e.g. 24.35."
      assert_equal 0, ExchangeRate.count
    end

    test "only configured currencies can be changed" do
      log_in_as_admin

      patch admin_exchange_rate_path("USD"), params: { rate: "1.1" }
      assert_response :not_found

      patch admin_exchange_rate_path("EUR"), params: { rate: "2" }
      assert_response :not_found
      assert_equal 0, ExchangeRate.count
    end
  end
end
