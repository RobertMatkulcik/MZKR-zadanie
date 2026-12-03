require "test_helper"

class CartTest < ActiveSupport::TestCase
  setup do
    @store = {}
    @cart = Cart.new(@store)
  end

  test "starts empty" do
    assert @cart.empty?
    assert_equal 0, @cart.count
    assert_equal 0, @cart.total_cents
  end

  test "adding the same product twice sums the quantities" do
    @cart.add(products(:guitar))
    @cart.add(products(:guitar), 2)

    assert_equal 3, @cart.quantity_of(products(:guitar))
    assert_equal 3, @cart.count
  end

  test "quantity is capped by the available stock" do
    assert_equal 2, @cart.add(products(:strings), 5)
    assert_equal 2, @cart.quantity_of(products(:strings))
  end

  test "a sold out product cannot be added" do
    @cart.add(products(:amp))

    assert @cart.empty?
  end

  test "setting the quantity to zero removes the product" do
    @cart.add(products(:guitar))
    @cart.set(products(:guitar), 0)

    assert @cart.empty?
  end

  test "computes totals from current product prices" do
    @cart.add(products(:guitar), 2)
    @cart.add(products(:strings), 1)

    assert_equal 2 * 27900 + 650, @cart.total_cents
    assert_equal [ "Ernie Ball Regular Slinky", "Yamaha Pacifica 112V" ], @cart.items.map { |item| item.product.full_name }
  end

  test "skips products that no longer exist" do
    @cart.add(products(:guitar))
    products(:guitar).destroy

    assert_empty @cart.items
    assert_equal 0, @cart.total_cents
  end

  test "holds a limited number of distinct products" do
    Cart::MAX_PRODUCTS.times { |i| @store["fake-#{i}"] = 1 }

    assert_equal 0, @cart.add(products(:guitar))
    assert_equal 0, @cart.quantity_of(products(:guitar))
  end

  test "stores only ids and quantities" do
    @cart.add(products(:guitar), 2)

    assert_equal({ products(:guitar).id.to_s => 2 }, @store)
  end
end
