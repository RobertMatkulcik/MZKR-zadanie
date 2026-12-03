require "test_helper"

class SessionsTest < ActionDispatch::IntegrationTest
  test "customer logs in and out" do
    get new_session_path
    assert_response :success

    log_in_as users(:jana)
    assert_redirected_to root_path
    follow_redirect!
    assert_select ".user-name", text: "Jana Nováková"
    assert_select "a", text: "Admin", count: 0

    delete session_path
    assert_redirected_to root_path
    follow_redirect!
    assert_select ".flash-notice", text: "You have been logged out."
    assert_select "a", text: "Log in"
  end

  test "administrator is taken to the back office" do
    log_in_as_admin

    assert_redirected_to admin_root_path
    follow_redirect!
    assert_response :success
    assert_select "a", text: "Admin"
  end

  test "e-mail is not case sensitive" do
    post session_path, params: { email: " JANA@example.com ", password: "secret12345" }

    assert_redirected_to root_path
  end

  test "rejects invalid credentials with the same message" do
    [ [ "jana@example.com", "wrong-password" ], [ "nobody@example.com", "secret12345" ], [ "", "" ] ].each do |email, password|
      post session_path, params: { email: email, password: password }

      assert_response :unprocessable_content
      assert_select ".flash-alert", text: "Invalid e-mail or password."
    end

    get orders_path
    assert_redirected_to new_session_path
  end

  test "logging in and out keeps the cart" do
    post cart_items_path, params: { product_id: products(:guitar).id, quantity: 2 }

    log_in_as users(:jana)
    get cart_path
    assert_select "nav", text: /Cart \(2\)/

    delete session_path
    get cart_path
    assert_select "nav", text: /Cart \(2\)/
  end

  test "administrator session expires after 30 minutes of inactivity" do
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
      assert_redirected_to new_session_path
    end
  end

  test "customer session lasts longer but still expires" do
    log_in_as users(:jana)

    travel 2.days do
      get orders_path
      assert_response :success
    end

    travel 30.days do
      get orders_path
      assert_redirected_to new_session_path
    end
  end

  test "session ends when the account is deleted" do
    log_in_as users(:jana)
    users(:jana).destroy!

    get orders_path

    assert_redirected_to new_session_path
  end

  test "login page redirects a logged-in user" do
    log_in_as users(:jana)

    get new_session_path

    assert_redirected_to root_path
  end
end
