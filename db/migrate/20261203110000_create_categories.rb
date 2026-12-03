class CreateCategories < ActiveRecord::Migration[8.1]
  def change
    create_table :categories do |t|
      t.string :name, null: false
      # URL-friendly identifier, e.g. "electric-guitars".
      t.string :slug, null: false, index: { unique: true }

      t.timestamps
    end

    add_reference :products, :category, null: false, foreign_key: true
    add_column :products, :brand, :string
  end
end
