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
    @cart.add(products(:mug))
    @cart.add(products(:mug), 2)

    assert_equal 3, @cart.quantity_of(products(:mug))
    assert_equal 3, @cart.count
  end

  test "quantity is capped by the available stock" do
    assert_equal 2, @cart.add(products(:pins), 5)
    assert_equal 2, @cart.quantity_of(products(:pins))
  end

  test "a sold out product cannot be added" do
    @cart.add(products(:beanie))

    assert @cart.empty?
  end

  test "setting the quantity to zero removes the product" do
    @cart.add(products(:mug))
    @cart.set(products(:mug), 0)

    assert @cart.empty?
  end

  test "computes totals from current product prices" do
    @cart.add(products(:mug), 2)
    @cart.add(products(:pins), 1)

    assert_equal 2 * 1290 + 650, @cart.total_cents
    assert_equal [ "Ceramic Mug", "Enamel Pin Set" ], @cart.items.map { |item| item.product.name }
  end

  test "skips products that no longer exist" do
    @cart.add(products(:mug))
    products(:mug).destroy

    assert_empty @cart.items
    assert_equal 0, @cart.total_cents
  end

  test "stores only ids and quantities" do
    @cart.add(products(:mug), 2)

    assert_equal({ products(:mug).id.to_s => 2 }, @store)
  end
end
