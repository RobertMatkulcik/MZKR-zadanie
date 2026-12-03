class CreateCategoryParameters < ActiveRecord::Migration[8.1]
  def change
    # A parameter is defined once per category (e.g. "Number of frets" for
    # electric guitars) and every product of that category may have a value.
    create_table :category_parameters do |t|
      t.references :category, null: false, foreign_key: true
      t.string :name_en, null: false
      t.string :name_sk
      t.integer :position, null: false, default: 0

      t.timestamps
    end

    create_table :product_parameters do |t|
      t.references :product, null: false, foreign_key: true
      t.references :category_parameter, null: false, foreign_key: true
      t.string :value, null: false

      t.timestamps

      t.index %i[product_id category_parameter_id], unique: true
    end
  end
end
