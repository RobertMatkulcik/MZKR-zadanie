class AddSalePricesAndCoupons < ActiveRecord::Migration[8.1]
  def change
    # Optional discounted price of a product, in base currency cents.
    add_column :products, :sale_price_cents, :integer
    add_check_constraint :products, "sale_price_cents IS NULL OR (sale_price_cents >= 0 AND sale_price_cents < price_cents)",
                         name: "products_sale_price_below_price"

    create_table :coupons do |t|
      # Stored upper-cased (see Coupon), so a plain unique index is sufficient.
      t.string :code, null: false, index: { unique: true }
      # 0 = percentage of the eligible items, 1 = fixed amount.
      t.integer :kind, null: false, default: 0
      t.integer :percent_off
      # Fixed discount in base currency cents.
      t.integer :amount_off_cents
      # Both dates are inclusive; an empty date means "no limit".
      t.date :valid_from
      t.date :valid_until
      t.boolean :applies_to_sale_items, null: false, default: false
      t.boolean :active, null: false, default: true

      t.timestamps

      t.check_constraint "percent_off IS NULL OR (percent_off BETWEEN 1 AND 100)", name: "coupons_percent_off_range"
      t.check_constraint "amount_off_cents IS NULL OR amount_off_cents > 0", name: "coupons_amount_off_positive"
    end

    # The coupon used and the discount it gave, in the currency of the order.
    # The code is a snapshot: the order stays intact when the coupon changes.
    add_column :orders, :coupon_code, :string
    add_column :orders, :discount_cents, :integer, null: false, default: 0
    add_check_constraint :orders, "discount_cents >= 0", name: "orders_discount_non_negative"
  end
end
