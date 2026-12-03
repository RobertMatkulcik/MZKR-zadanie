require "test_helper"

class RegistrationsTest < ActionDispatch::IntegrationTest
  setup do
    @params = {
      customer: { name: "Eva Malá", email: "eva@example.com", password: "long-enough", password_confirmation: "long-enough" }
    }
  end

  test "registers a customer and logs them in" do
    get new_registration_path
    assert_response :success

    assert_difference -> { Customer.count } => 1, -> { AdminUser.count } => 0 do
      post registration_path, params: @params
    end

    assert_redirected_to root_path
    follow_redirect!
    assert_select ".user-name", text: "Eva Malá"
  end

  test "a registered customer has no access to the back office" do
    post registration_path, params: @params

    get admin_orders_path

    assert_redirected_to new_admin_session_path
  end

  test "shows validation errors" do
    assert_no_difference -> { Customer.count } do
      post registration_path, params: { customer: { name: "", email: "jana@example.com", password: "short", password_confirmation: "other" } }
    end

    assert_response :unprocessable_content
    assert_select "#error_explanation li", text: "Name can't be blank"
    assert_select "#error_explanation li", text: "Email has already been taken"
    assert_select "#error_explanation li", text: "Password is too short (minimum is 8 characters)"
    assert_select "#error_explanation li", text: "Password confirmation doesn't match Password"
  end

  test "registration page redirects a logged-in customer" do
    log_in_as customers(:jana)

    get new_registration_path

    assert_redirected_to root_path
  end
end
