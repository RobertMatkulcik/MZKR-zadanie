class CreateProducts < ActiveRecord::Migration[8.1]
  def change
    create_table :products do |t|
      t.string :name, null: false
      t.text :description
      # Money is stored as an integer number of cents to avoid float rounding.
      t.integer :price_cents, null: false
      t.integer :stock, null: false, default: 0

      t.timestamps

      t.check_constraint "price_cents >= 0", name: "products_price_cents_non_negative"
      t.check_constraint "stock >= 0", name: "products_stock_non_negative"
    end
  end
end
