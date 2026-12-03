class CreateOrders < ActiveRecord::Migration[8.1]
  def change
    create_table :orders do |t|
      # Public, unguessable identifier used in URLs instead of the sequential id.
      t.string :token, null: false, index: { unique: true }
      t.integer :status, null: false, default: 0

      t.string :customer_name, null: false
      t.string :email, null: false
      t.string :phone
      t.string :street, null: false
      t.string :city, null: false
      t.string :postal_code, null: false
      t.text :note

      t.integer :total_cents, null: false

      t.timestamps
    end

    create_table :order_items do |t|
      t.references :order, null: false, foreign_key: true
      t.references :product, null: false, foreign_key: true
      # Snapshot of the product at the time of purchase, so later changes of
      # the catalogue do not rewrite existing orders.
      t.string :product_name, null: false
      t.integer :unit_price_cents, null: false
      t.integer :quantity, null: false

      t.timestamps

      t.check_constraint "quantity > 0", name: "order_items_quantity_positive"
    end
  end
end
