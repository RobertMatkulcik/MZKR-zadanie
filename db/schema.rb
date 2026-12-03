# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_03_133000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "admin_users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_admin_users_on_email", unique: true
  end

  create_table "categories", force: :cascade do |t|
    t.string "name_en", null: false
    t.string "slug", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name_sk"
    t.index ["slug"], name: "index_categories_on_slug", unique: true
  end

  create_table "category_parameters", force: :cascade do |t|
    t.bigint "category_id", null: false
    t.string "name_en", null: false
    t.string "name_sk"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_category_parameters_on_category_id"
  end

  create_table "coupons", force: :cascade do |t|
    t.string "code", null: false
    t.integer "kind", default: 0, null: false
    t.integer "percent_off"
    t.integer "amount_off_cents"
    t.date "valid_from"
    t.date "valid_until"
    t.boolean "applies_to_sale_items", default: false, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_coupons_on_code", unique: true
    t.check_constraint "amount_off_cents IS NULL OR amount_off_cents > 0", name: "coupons_amount_off_positive"
    t.check_constraint "percent_off IS NULL OR percent_off >= 1 AND percent_off <= 100", name: "coupons_percent_off_range"
  end

  create_table "customers", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_customers_on_email", unique: true
  end

  create_table "exchange_rates", force: :cascade do |t|
    t.string "currency", null: false
    t.decimal "rate", precision: 12, scale: 6, null: false
    t.date "valid_on", null: false
    t.string "source", null: false
    t.boolean "manual", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["currency"], name: "index_exchange_rates_on_currency", unique: true
    t.check_constraint "rate > 0::numeric", name: "exchange_rates_rate_positive"
  end

  create_table "invoices", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.integer "kind", default: 0, null: false
    t.integer "year", null: false
    t.integer "sequence", null: false
    t.string "number", null: false
    t.bigint "corrected_invoice_id"
    t.date "issued_on", null: false
    t.date "due_on"
    t.string "currency", null: false
    t.integer "total_cents", null: false
    t.jsonb "supplier", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["corrected_invoice_id"], name: "index_invoices_on_corrected_invoice_id"
    t.index ["kind", "year", "sequence"], name: "index_invoices_on_kind_and_year_and_sequence", unique: true
    t.index ["number"], name: "index_invoices_on_number", unique: true
    t.index ["order_id"], name: "index_invoices_on_order_id"
  end

  create_table "order_items", force: :cascade do |t|
    t.integer "order_id", null: false
    t.integer "product_id", null: false
    t.string "product_name", null: false
    t.integer "unit_price_cents", null: false
    t.integer "quantity", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_id"], name: "index_order_items_on_order_id"
    t.index ["product_id"], name: "index_order_items_on_product_id"
    t.check_constraint "quantity > 0", name: "order_items_quantity_positive"
  end

  create_table "order_status_changes", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.integer "from_status"
    t.integer "to_status", null: false
    t.bigint "admin_user_id"
    t.datetime "created_at", null: false
    t.index ["admin_user_id"], name: "index_order_status_changes_on_admin_user_id"
    t.index ["order_id"], name: "index_order_status_changes_on_order_id"
  end

  create_table "orders", force: :cascade do |t|
    t.string "token", null: false
    t.integer "status", default: 0, null: false
    t.string "customer_name", null: false
    t.string "email", null: false
    t.string "phone"
    t.string "street", null: false
    t.string "city", null: false
    t.string "postal_code", null: false
    t.text "note"
    t.integer "total_cents", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "customer_id"
    t.string "currency", default: "EUR", null: false
    t.decimal "exchange_rate", precision: 12, scale: 6, default: "1.0", null: false
    t.string "coupon_code"
    t.integer "discount_cents", default: 0, null: false
    t.index ["customer_id"], name: "index_orders_on_customer_id"
    t.index ["token"], name: "index_orders_on_token", unique: true
    t.check_constraint "discount_cents >= 0", name: "orders_discount_non_negative"
  end

  create_table "product_parameters", force: :cascade do |t|
    t.bigint "product_id", null: false
    t.bigint "category_parameter_id", null: false
    t.string "value", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_parameter_id"], name: "index_product_parameters_on_category_parameter_id"
    t.index ["product_id", "category_parameter_id"], name: "idx_on_product_id_category_parameter_id_ba48bd5548", unique: true
    t.index ["product_id"], name: "index_product_parameters_on_product_id"
  end

  create_table "products", force: :cascade do |t|
    t.string "name", null: false
    t.text "description_en"
    t.integer "price_cents", null: false
    t.integer "stock", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "category_id", null: false
    t.string "brand"
    t.text "description_sk"
    t.integer "sale_price_cents"
    t.index ["category_id"], name: "index_products_on_category_id"
    t.check_constraint "price_cents >= 0", name: "products_price_cents_non_negative"
    t.check_constraint "sale_price_cents IS NULL OR sale_price_cents >= 0 AND sale_price_cents < price_cents", name: "products_sale_price_below_price"
    t.check_constraint "stock >= 0", name: "products_stock_non_negative"
  end

  create_table "settings", force: :cascade do |t|
    t.string "key", null: false
    t.string "value", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_settings_on_key", unique: true
  end

  add_foreign_key "category_parameters", "categories"
  add_foreign_key "invoices", "invoices", column: "corrected_invoice_id"
  add_foreign_key "invoices", "orders"
  add_foreign_key "order_items", "orders"
  add_foreign_key "order_items", "products"
  add_foreign_key "order_status_changes", "admin_users"
  add_foreign_key "order_status_changes", "orders"
  add_foreign_key "orders", "customers"
  add_foreign_key "product_parameters", "category_parameters"
  add_foreign_key "product_parameters", "products"
  add_foreign_key "products", "categories"
end
