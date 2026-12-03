require "test_helper"

class UserTest < ActiveSupport::TestCase
  setup do
    @attributes = { name: "Eva Malá", email: "eva@example.com", password: "long-enough", password_confirmation: "long-enough" }
  end

  test "is a customer by default" do
    user = User.create!(@attributes)

    assert user.customer?
    assert_not user.admin?
  end

  test "stores the password only as a digest" do
    user = User.create!(@attributes)

    assert_not_equal "long-enough", user.password_digest
    assert user.authenticate("long-enough")
    assert_not user.authenticate("something-else")
  end

  test "requires a password of at least 8 characters" do
    user = User.new(@attributes.merge(password: "short", password_confirmation: "short"))

    assert_not user.valid?
    assert_includes user.errors[:password], "is too short (minimum is 8 characters)"
  end

  test "requires a matching password confirmation" do
    user = User.new(@attributes.merge(password_confirmation: "different-one"))

    assert_not user.valid?
    assert user.errors[:password_confirmation].any?
  end

  test "normalizes the e-mail and enforces uniqueness regardless of case" do
    user = User.new(@attributes.merge(email: "  JANA@Example.com "))

    assert_not user.valid?
    assert_equal "jana@example.com", user.email
    assert_includes user.errors[:email], "has already been taken"
  end

  test "rejects a malformed e-mail" do
    user = User.new(@attributes.merge(email: "nope"))

    assert_not user.valid?
    assert_includes user.errors[:email], "is invalid"
  end

  test "administrators have a much shorter session timeout" do
    assert_equal 30.minutes, users(:admin).session_timeout
    assert_equal 14.days, users(:jana).session_timeout
  end

  test "deleting a user keeps their orders" do
    cart = Cart.new({})
    cart.add(products(:guitar), 1)
    order = Order.place(cart: cart, user: users(:jana), attributes: {
      customer_name: "Jana Nováková", email: "jana@example.com", street: "Hlavná 1", city: "Bratislava", postal_code: "811 01"
    })

    users(:jana).destroy!

    assert_nil order.reload.user
  end
end
