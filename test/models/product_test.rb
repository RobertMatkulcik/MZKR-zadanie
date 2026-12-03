require "test_helper"

class ProductTest < ActiveSupport::TestCase
  test "requires a name" do
    product = Product.new(price_cents: 100, stock: 1)

    assert_not product.valid?
    assert_includes product.errors[:name], "can't be blank"
  end

  test "rejects a negative price and stock" do
    product = Product.new(name: "Thing", price_cents: -1, stock: -1)

    assert_not product.valid?
    assert product.errors[:price_cents].any?
    assert product.errors[:stock].any?
  end

  test "in_stock? reflects the stock level" do
    assert products(:mug).in_stock?
    assert_not products(:beanie).in_stock?
  end
end
