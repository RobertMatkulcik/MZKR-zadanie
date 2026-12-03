require "test_helper"

module Admin
  class SessionsTest < ActionDispatch::IntegrationTest
    test "logs in with valid credentials" do
      get new_admin_session_path
      assert_response :success

      post admin_session_path, params: { name: "admin", password: "admin" }

      assert_redirected_to admin_root_path
      follow_redirect!
      assert_response :success
      assert_select "button", text: "Log out"
    end

    test "rejects invalid credentials" do
      [ [ "admin", "wrong" ], [ "wrong", "admin" ], [ "", "" ] ].each do |name, password|
        post admin_session_path, params: { name: name, password: password }

        assert_response :unprocessable_content
        assert_select ".flash-alert", text: "Invalid name or password."
      end

      get admin_orders_path
      assert_redirected_to new_admin_session_path
    end

    test "logs out" do
      log_in_as_admin

      delete admin_session_path
      assert_redirected_to root_path
      follow_redirect!
      assert_select ".flash-notice", text: "You have been logged out."
      assert_select "button", text: "Log out", count: 0

      get admin_orders_path
      assert_redirected_to new_admin_session_path
    end

    test "logging in and out keeps the cart" do
      post cart_items_path, params: { product_id: products(:guitar).id, quantity: 2 }

      log_in_as_admin
      get cart_path
      assert_select "nav", text: /Cart \(2\)/

      delete admin_session_path
      get cart_path
      assert_select "nav", text: /Cart \(2\)/
    end

    test "login page redirects an already logged-in administrator" do
      log_in_as_admin

      get new_admin_session_path

      assert_redirected_to admin_root_path
    end
  end
end
