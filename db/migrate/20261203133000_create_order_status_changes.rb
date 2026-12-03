class CreateOrderStatusChanges < ActiveRecord::Migration[8.1]
  def change
    # History of an order: one row for its creation and one for every change
    # of status. Rows are only ever added.
    create_table :order_status_changes do |t|
      t.references :order, null: false, foreign_key: true
      # Empty for the first row (the order was created).
      t.integer :from_status
      t.integer :to_status, null: false
      # The administrator who made the change; empty for changes made by the
      # shop itself (placing the order).
      t.references :admin_user, foreign_key: true

      t.datetime :created_at, null: false
    end

    reversible do |direction|
      direction.up do
        # Existing orders get their creation recorded.
        execute <<~SQL
          INSERT INTO order_status_changes (order_id, to_status, created_at)
          SELECT id, 0, created_at FROM orders
        SQL
        execute <<~SQL
          INSERT INTO order_status_changes (order_id, from_status, to_status, created_at)
          SELECT id, 0, status, updated_at FROM orders WHERE status <> 0
        SQL
      end
    end
  end
end
