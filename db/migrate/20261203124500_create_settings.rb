class CreateSettings < ActiveRecord::Migration[8.1]
  def change
    # Shop-wide settings editable in the back office, one row per setting.
    create_table :settings do |t|
      t.string :key, null: false, index: { unique: true }
      t.string :value, null: false

      t.timestamps
    end
  end
end
