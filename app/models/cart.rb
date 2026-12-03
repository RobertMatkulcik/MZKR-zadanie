# Shopping cart backed by the session. It only stores product ids and
# quantities; names and prices are always read fresh from the database.
class Cart
  Item = Data.define(:product, :quantity) do
    def total_cents
      product.price_cents * quantity
    end
  end

  # The session is stored in a cookie limited to 4 kB, so the number of
  # distinct products is capped well below that.
  MAX_PRODUCTS = 50

  # +store+ is a hash of product id (string) => quantity, kept in the session.
  def initialize(store)
    @store = store
  end

  # Adds the product and returns the resulting quantity, which is capped by
  # the available stock.
  def add(product, quantity = 1)
    set(product, quantity_of(product) + quantity.to_i)
  end

  # Sets the quantity of the product; zero or less removes it from the cart.
  def set(product, quantity)
    quantity = quantity.to_i.clamp(0, product.stock)
    quantity = 0 if full? && !@store.key?(key(product))

    if quantity.zero?
      remove(product)
    else
      @store[key(product)] = quantity
    end

    quantity
  end

  def remove(product)
    @store.delete(key(product))
  end

  def clear
    @store.clear
  end

  def quantity_of(product)
    @store.fetch(key(product), 0)
  end

  # Products deleted in the meantime are silently skipped.
  def items
    products = Product.where(id: @store.keys).alphabetical

    products.map { |product| Item.new(product: product, quantity: quantity_of(product)) }
  end

  def total_cents
    items.sum(&:total_cents)
  end

  # Total in the given currency. Unit prices are converted first and then
  # multiplied, the same way an order does it, so both always agree.
  def total_cents_in(currency)
    items.sum { |item| currency.convert(item.product.price_cents) * item.quantity }
  end

  def count
    @store.values.sum
  end

  def empty?
    @store.empty?
  end

  def full?
    @store.size >= MAX_PRODUCTS
  end

  private
    def key(product)
      product.id.to_s
    end
end
