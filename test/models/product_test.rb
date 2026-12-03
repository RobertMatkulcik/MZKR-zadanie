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

  test "sale price replaces the regular price" do
    assert products(:tuner).on_sale?
    assert_equal 7900, products(:tuner).current_price_cents
    assert_not products(:guitar).on_sale?
    assert_equal 27900, products(:guitar).current_price_cents
  end

  test "sale price must be lower than the price" do
    product = products(:guitar)

    product.sale_price = "279"
    assert_not product.valid?
    assert product.errors[:sale_price].any?

    product.sale_price = "abc"
    assert_not product.valid?
    assert_includes product.errors[:sale_price], "is invalid"

    product.sale_price = "249,90"
    assert product.valid?
    assert_equal 24990, product.sale_price_cents
  end

  test "an empty sale price ends the sale" do
    product = products(:tuner)

    product.update!(sale_price: "")

    assert_not product.reload.on_sale?
  end

  test "price accepts a decimal comma and rejects nonsense" do
    product = products(:guitar)

    product.price = "299,5"
    assert_equal 29950, product.price_cents

    product.price = "12.345"
    assert_not product.valid?
    assert_equal 29950, product.price_cents
    assert_equal "12.345", product.price
  end

  test "in_stock? reflects the stock level" do
    assert products(:guitar).in_stock?
    assert_not products(:amp).in_stock?
  end
end
