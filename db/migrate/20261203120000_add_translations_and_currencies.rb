class AddTranslationsAndCurrencies < ActiveRecord::Migration[8.1]
  def change
    # Translated texts live in one column per language (see Translatable).
    rename_column :categories, :name, :name_en
    add_column :categories, :name_sk, :string

    rename_column :products, :description, :description_en
    add_column :products, :description_sk, :text

    # An order remembers the currency the customer paid in and the exchange
    # rate used, so it never changes when the rates do. Amounts on the order
    # and its items are stored in that currency.
    add_column :orders, :currency, :string, null: false, default: "EUR"
    add_column :orders, :exchange_rate, :decimal, precision: 12, scale: 6, null: false, default: 1
  end
end
