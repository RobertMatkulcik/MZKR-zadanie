# Customers and administrators are separate kinds of accounts with separate
# tables, so an administrator account can never be created or reached through
# the customer-facing part of the shop.
class SplitUsersIntoCustomersAndAdminUsers < ActiveRecord::Migration[8.1]
  def up
    create_table :customers do |t|
      t.string :name, null: false
      # Stored lower-cased (see Account), so a plain unique index is sufficient.
      t.string :email, null: false, index: { unique: true }
      t.string :password_digest, null: false

      t.timestamps
    end

    create_table :admin_users do |t|
      t.string :name, null: false
      t.string :email, null: false, index: { unique: true }
      t.string :password_digest, null: false

      t.timestamps
    end

    # Orders placed without an account have no customer.
    add_reference :orders, :customer, null: true, foreign_key: true

    execute <<~SQL
      INSERT INTO customers (name, email, password_digest, created_at, updated_at)
      SELECT name, email, password_digest, created_at, updated_at FROM users WHERE role = 0
    SQL
    execute <<~SQL
      INSERT INTO admin_users (name, email, password_digest, created_at, updated_at)
      SELECT name, email, password_digest, created_at, updated_at FROM users WHERE role = 1
    SQL
    execute <<~SQL
      UPDATE orders
      SET customer_id = customers.id
      FROM users
      JOIN customers ON customers.email = users.email
      WHERE orders.user_id = users.id
    SQL

    remove_reference :orders, :user, foreign_key: true
    drop_table :users
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
