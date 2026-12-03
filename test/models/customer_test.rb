require "test_helper"

class CustomerTest < ActiveSupport::TestCase
  setup do
    @attributes = { name: "Eva Malá", email: "eva@example.com", password: "long-enough", password_confirmation: "long-enough" }
  end

  test "stores the password only as a digest" do
    customer = Customer.create!(@attributes)

    assert_not_equal "long-enough", customer.password_digest
    assert customer.authenticate("long-enough")
    assert_not customer.authenticate("something-else")
  end

  test "requires a password of at least 8 characters" do
    customer = Customer.new(@attributes.merge(password: "short", password_confirmation: "short"))

    assert_not customer.valid?
    assert_includes customer.errors[:password], "is too short (minimum is 8 characters)"
  end

  test "requires a matching password confirmation" do
    customer = Customer.new(@attributes.merge(password_confirmation: "different-one"))

    assert_not customer.valid?
    assert customer.errors[:password_confirmation].any?
  end

  test "normalizes the e-mail and enforces uniqueness regardless of case" do
    customer = Customer.new(@attributes.merge(email: "  JANA@Example.com "))

    assert_not customer.valid?
    assert_equal "jana@example.com", customer.email
    assert_includes customer.errors[:email], "has already been taken"
  end

  test "rejects a malformed e-mail" do
    customer = Customer.new(@attributes.merge(email: "nope"))

    assert_not customer.valid?
    assert_includes customer.errors[:email], "is invalid"
  end

  test "deleting a customer keeps their orders" do
    cart = Cart.new({})
    cart.add(products(:guitar), 1)
    order = Order.place(cart: cart, customer: customers(:jana), attributes: {
      customer_name: "Jana Nováková", email: "jana@example.com", street: "Hlavná 1", city: "Bratislava", postal_code: "811 01"
    })

    customers(:jana).destroy!

    assert_nil order.reload.customer
  end
end
