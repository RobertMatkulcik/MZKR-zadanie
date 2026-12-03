require "test_helper"

module Admin
  class SessionsTest < ActionDispatch::IntegrationTest
    test "administrator logs in and out" do
      get new_admin_session_path
      assert_response :success

      log_in_as_admin
      assert_redirected_to admin_root_path
      follow_redirect!
      assert_response :success
      assert_select ".admin-bar", text: /Administrator/

      delete admin_session_path
      assert_redirected_to new_admin_session_path

      get admin_orders_path
      assert_redirected_to new_admin_session_path
    end

    test "rejects invalid credentials" do
      [ [ "admin@example.com", "wrong-password" ], [ "nobody@example.com", "secret12345" ], [ "", "" ] ].each do |email, password|
        post admin_session_path, params: { email: email, password: password }

        assert_response :unprocessable_content
        assert_select ".flash-alert", text: "Invalid e-mail or password."
      end

      get admin_orders_path
      assert_redirected_to new_admin_session_path
    end

    test "customer credentials do not work in the admin login" do
      post admin_session_path, params: { email: customers(:jana).email, password: "secret12345" }

      assert_response :unprocessable_content

      get admin_orders_path
      assert_redirected_to new_admin_session_path
    end

    test "customer and administrator logins are independent" do
      log_in_as customers(:jana)
      log_in_as_admin

      get orders_path
      assert_response :success
      get admin_orders_path
      assert_response :success

      delete admin_session_path
      get orders_path
      assert_response :success
      get admin_orders_path
      assert_redirected_to new_admin_session_path
    end

    test "session expires after 30 minutes of inactivity" do
      log_in_as_admin

      travel 29.minutes do
        get admin_orders_path
        assert_response :success
      end

      # The previous request extended the session.
      travel 50.minutes do
        get admin_orders_path
        assert_response :success
      end

      travel 90.minutes do
        get admin_orders_path
        assert_redirected_to new_admin_session_path
      end
    end

    test "session ends when the administrator account is deleted" do
      log_in_as_admin
      admin_users(:admin).destroy!

      get admin_orders_path

      assert_redirected_to new_admin_session_path
    end

    test "login page redirects a logged-in administrator" do
      log_in_as_admin

      get new_admin_session_path

      assert_redirected_to admin_root_path
    end
  end
end
