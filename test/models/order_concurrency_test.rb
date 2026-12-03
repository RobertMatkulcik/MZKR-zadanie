require "test_helper"

# Orders placed at the same moment from several database connections. These
# tests need real, committed transactions, so they do not run inside the usual
# per-test transaction and clean up after themselves.
class OrderConcurrencyTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  ATTRIBUTES = {
    customer_name: "Jana Nováková", email: "jana@example.com", street: "Hlavná 1", city: "Bratislava", postal_code: "811 01"
  }.freeze

  setup do
    @category = Category.create!(name_en: "Concurrency #{SecureRandom.hex(4)}")
    @products = []
  end

  teardown do
    orders = Order.joins(:order_items).where(order_items: { product_id: @products.map(&:id) }).distinct.to_a
    Invoice.where(order: orders).delete_all
    OrderStatusChange.where(order: orders).delete_all
    OrderItem.where(order: orders).delete_all
    Order.where(id: orders.map(&:id)).delete_all
    Product.where(id: @products.map(&:id)).delete_all
    @category.destroy!
  end

  def create_product(stock:)
    Product.create!(category: @category, name: "Product #{SecureRandom.hex(4)}", price_cents: 1000, stock: stock)
      .tap { |product| @products << product }
  end

  # Places one order per given cart, all at once, each on its own connection.
  # Returns the placed orders (persisted or not) in the order of the carts.
  def place_simultaneously(carts)
    ready = Queue.new
    start = Queue.new

    threads = carts.map do |contents|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          start.pop
          Order.place(cart: Cart.new(contents.transform_keys(&:to_s)), attributes: ATTRIBUTES)
        end
      end
    end

    carts.size.times { ready.pop }
    carts.size.times { start << true }
    threads.map(&:value)
  end

  # Runs the given blocks at once, each on its own connection, and returns
  # their results in the same order. The number of blocks must fit into the
  # connection pool.
  def simultaneously(blocks)
    assert_operator blocks.size, :<=, ActiveRecord::Base.connection_pool.size

    ready = Queue.new
    start = Queue.new

    threads = blocks.map do |block|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          start.pop
          block.call
        end
      end
    end

    blocks.size.times { ready.pop }
    blocks.size.times { start << true }
    threads.map(&:value)
  end

  def place(contents)
    Order.place(cart: Cart.new(contents.transform_keys(&:to_s)), attributes: ATTRIBUTES)
  end

  test "an order changes status only once when two changes arrive together" do
    product = create_product(stock: 5)
    order = place(product.id => 2)

    results = simultaneously(Array.new(4) { -> { Order.find(order.id).cancel } })

    assert_equal 1, results.count(true)
    # The stock was returned exactly once.
    assert_equal 5, product.reload.stock
    assert_equal 2, order.status_changes.count
  end

  test "cancellations and new orders with the same products do not deadlock" do
    first = create_product(stock: 20)
    second = create_product(stock: 20)
    # Items are stored in the opposite order to the one used for locking.
    existing = Array.new(2) { place(second.id => 1, first.id => 1) }

    actions = existing.map { |order| -> { Order.find(order.id).cancel } } +
              Array.new(2) { -> { place(first.id => 1, second.id => 1).persisted? } }
    results = simultaneously(actions)

    assert results.all?
    assert_equal 18, first.reload.stock
    assert_equal 18, second.reload.stock
  end

  test "invoices issued at the same moment get unique consecutive numbers" do
    product = create_product(stock: 10)
    orders = Array.new(5) { place(product.id => 1) }
    before = Invoice.invoice.where(year: Date.current.year).maximum(:sequence).to_i

    results = simultaneously(orders.map { |order| -> { Order.find(order.id).ship } })

    assert results.all?
    sequences = Invoice.where(order: orders).pluck(:sequence).sort
    assert_equal ((before + 1)..(before + 5)).to_a, sequences
  end

  test "the last piece is sold only once" do
    product = create_product(stock: 1)

    orders = place_simultaneously(Array.new(4) { { product.id => 1 } })

    assert_equal 1, orders.count(&:persisted?)
    assert_equal 0, product.reload.stock
    rejected = orders.reject(&:persisted?)
    assert_equal 3, rejected.size
    assert rejected.all? { |order| order.errors[:base].any? { |message| message.include?("sold out") } }
  end

  test "never sells more than is in stock" do
    product = create_product(stock: 3)

    orders = place_simultaneously(Array.new(5) { { product.id => 1 } })

    assert_equal 3, orders.count(&:persisted?)
    assert_equal 0, product.reload.stock
    assert_equal 3, OrderItem.where(product: product).sum(:quantity)
  end

  test "stock always matches what was actually ordered" do
    product = create_product(stock: 10)

    orders = place_simultaneously([ 4, 3, 4, 2, 3 ].map { |quantity| { product.id => quantity } })

    sold = OrderItem.where(product: product).sum(:quantity)
    assert_operator sold, :<=, 10
    assert_equal 10 - sold, product.reload.stock
    assert_equal sold, orders.select(&:persisted?).sum { |order| order.order_items.sum(&:quantity) }
  end

  test "orders with the same products in a different order do not deadlock" do
    first = create_product(stock: 10)
    second = create_product(stock: 10)
    carts = [
      { first.id => 1, second.id => 1 }, { second.id => 1, first.id => 1 },
      { first.id => 1, second.id => 1 }, { second.id => 1, first.id => 1 }
    ]

    orders = place_simultaneously(carts)

    assert orders.all?(&:persisted?)
    assert_equal 6, first.reload.stock
    assert_equal 6, second.reload.stock
  end
end
