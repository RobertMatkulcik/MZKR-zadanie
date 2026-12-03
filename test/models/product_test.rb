require "test_helper"

class ProductTest < ActiveSupport::TestCase
  test "requires a name" do
    product = Product.new(category: categories(:guitars), price_cents: 100, stock: 1)

    assert_not product.valid?
    assert_includes product.errors[:name], "can't be blank"
  end

  test "rejects a negative price and stock" do
    product = Product.new(name: "Thing", price_cents: -1, stock: -1)

    assert_not product.valid?
    assert product.errors[:price_cents].any?
    assert product.errors[:stock].any?
  end

  test "requires a category" do
    product = Product.new(name: "Thing", price_cents: 100, stock: 1)

    assert_not product.valid?
    assert_includes product.errors[:category], "must exist"
  end

  test "full_name combines brand and name" do
    assert_equal "Yamaha Pacifica 112V", products(:guitar).full_name
    assert_equal "Thing", Product.new(name: "Thing").full_name
  end

  test "in_stock? reflects the stock level" do
    assert products(:guitar).in_stock?
    assert_not products(:amp).in_stock?
  end
end
