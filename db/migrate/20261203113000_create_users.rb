class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :name, null: false
      # Stored lower-cased (see User), so a plain unique index is sufficient.
      t.string :email, null: false, index: { unique: true }
      t.string :password_digest, null: false
      t.integer :role, null: false, default: 0

      t.timestamps
    end

    # Orders placed without an account have no user.
    add_reference :orders, :user, null: true, foreign_key: true
  end
end
