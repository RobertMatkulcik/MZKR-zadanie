require "test_helper"

class SessionsTest < ActionDispatch::IntegrationTest
  test "customer logs in and out" do
    get new_session_path
    assert_response :success

    log_in_as customers(:jana)
    assert_redirected_to root_path
    follow_redirect!
    assert_select ".user-name", text: "Jana Nováková"

    delete session_path
    assert_redirected_to root_path
    follow_redirect!
    assert_select ".flash-notice", text: "You have been logged out."
    assert_select "a", text: "Log in"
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

  test "administrator credentials do not work in the customer login" do
    post session_path, params: { email: admin_users(:admin).email, password: "secret12345" }

    assert_response :unprocessable_content

    get orders_path
    assert_redirected_to new_session_path
  end

  test "logging in and out keeps the cart" do
    post cart_items_path, params: { product_id: products(:guitar).id, quantity: 2 }

    log_in_as customers(:jana)
    get cart_path
    assert_select "nav", text: /Cart \(2\)/

    delete session_path
    get cart_path
    assert_select "nav", text: /Cart \(2\)/
  end

  test "session stays valid for days but expires eventually" do
    log_in_as customers(:jana)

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
    log_in_as customers(:jana)
    customers(:jana).destroy!

    get orders_path

    assert_redirected_to new_session_path
  end

  test "login page redirects a logged-in customer" do
    log_in_as customers(:jana)

    get new_session_path

    assert_redirected_to root_path
  end
end
