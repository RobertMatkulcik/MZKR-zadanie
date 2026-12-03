class CreateInvoices < ActiveRecord::Migration[8.1]
  def change
    # Accounting documents of an order: the invoice issued when the order is
    # shipped and, if the goods are returned, a credit note that reverses it.
    create_table :invoices do |t|
      t.references :order, null: false, foreign_key: true
      # 0 = invoice, 1 = credit note.
      t.integer :kind, null: false, default: 0
      # Numbers form a gapless sequence per kind and year, e.g. INV-2026-00001.
      t.integer :year, null: false
      t.integer :sequence, null: false
      t.string :number, null: false, index: { unique: true }
      # The invoice a credit note corrects.
      t.references :corrected_invoice, foreign_key: { to_table: :invoices }
      t.date :issued_on, null: false
      t.date :due_on
      t.string :currency, null: false
      # Negative for a credit note.
      t.integer :total_cents, null: false
      # Supplier details as they were when the document was issued.
      t.jsonb :supplier, null: false, default: {}

      t.timestamps

      t.index %i[kind year sequence], unique: true
    end
  end
end
