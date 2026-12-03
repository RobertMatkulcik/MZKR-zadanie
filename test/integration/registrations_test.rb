require "test_helper"

class RegistrationsTest < ActionDispatch::IntegrationTest
  setup do
    @params = {
      user: { name: "Eva Malá", email: "eva@example.com", password: "long-enough", password_confirmation: "long-enough" }
    }
  end

  test "registers a customer and logs them in" do
    get new_registration_path
    assert_response :success

    assert_difference -> { User.count } => 1 do
      post registration_path, params: @params
    end

    assert_redirected_to root_path
    follow_redirect!
    assert_select ".user-name", text: "Eva Malá"
    assert User.find_by!(email: "eva@example.com").customer?
  end

  test "the role cannot be chosen during registration" do
    post registration_path, params: { user: @params[:user].merge(role: "admin") }

    user = User.find_by!(email: "eva@example.com")
    assert user.customer?

    get admin_orders_path
    assert_response :not_found
  end

  test "shows validation errors" do
    assert_no_difference -> { User.count } do
      post registration_path, params: { user: { name: "", email: "jana@example.com", password: "short", password_confirmation: "other" } }
    end

    assert_response :unprocessable_content
    assert_select "#error_explanation li", text: "Name can't be blank"
    assert_select "#error_explanation li", text: "Email has already been taken"
    assert_select "#error_explanation li", text: "Password is too short (minimum is 8 characters)"
    assert_select "#error_explanation li", text: "Password confirmation doesn't match Password"
  end

  test "registration page redirects a logged-in user" do
    log_in_as users(:jana)

    get new_registration_path

    assert_redirected_to root_path
  end
end
