require "test_helper"

class AdminUserTest < ActiveSupport::TestCase
  test "has the same account rules as a customer" do
    admin = AdminUser.new(name: "", email: "ADMIN@example.com", password: "short")

    assert_not admin.valid?
    assert_includes admin.errors[:name], "can't be blank"
    assert_includes admin.errors[:email], "has already been taken"
    assert_includes admin.errors[:password], "is too short (minimum is 8 characters)"
  end

  test "the same e-mail may exist as a customer and as an administrator" do
    admin = AdminUser.new(name: "Jana", email: customers(:jana).email, password: "long-enough")

    assert admin.valid?
  end

  test "is logged out sooner than a customer" do
    assert_operator AdminUser::SESSION_TIMEOUT, :<, Customer::SESSION_TIMEOUT
  end
end
