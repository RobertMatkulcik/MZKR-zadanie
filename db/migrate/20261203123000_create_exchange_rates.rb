class CreateExchangeRates < ActiveRecord::Migration[8.1]
  def change
    # Latest known rate of each foreign currency against the euro. One row per
    # currency, updated in place by UpdateExchangeRatesJob.
    create_table :exchange_rates do |t|
      t.string :currency, null: false, index: { unique: true }
      t.decimal :rate, precision: 12, scale: 6, null: false
      # The day the rate was published for and where it came from.
      t.date :valid_on, null: false
      t.string :source, null: false
      # A rate entered by an administrator; the automatic update leaves it alone.
      t.boolean :manual, null: false, default: false

      t.timestamps

      t.check_constraint "rate > 0", name: "exchange_rates_rate_positive"
    end
  end
end
