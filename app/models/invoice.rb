# An accounting document of an order: the invoice issued when the order is
# shipped, or a credit note that reverses the invoice when the goods come back. Documents are never edited or deleted once issued; a
# mistake or a cancellation is corrected by issuing a credit note.
#
# The document itself stores only what is not already frozen on the order
# (number, dates, supplier). Items, prices and customer details are read from
# the order, which keeps its own snapshot of them.
class Invoice < ApplicationRecord
  PREFIXES = { "invoice" => "INV", "credit_note" => "CN" }.freeze
  # Key of the database lock that serialises numbering.
  NUMBERING_LOCK = 20_261_203

  belongs_to :order
  belongs_to :corrected_invoice, class_name: "Invoice", optional: true
  has_one :credit_note, class_name: "Invoice", foreign_key: :corrected_invoice_id,
                        inverse_of: :corrected_invoice, dependent: :restrict_with_error

  enum :kind, { invoice: 0, credit_note: 1 }

  validates :number, presence: true, uniqueness: true
  validates :issued_on, :currency, :total_cents, presence: true
  validates :corrected_invoice, presence: true, if: :credit_note?

  # Issues the invoice of an order that is being shipped. Called inside the
  # transaction that changes the status, so a failed change leaves no gap in
  # the numbering. An order has at most one invoice.
  def self.issue_for(order)
    return order.invoice if order.invoice

    issue(order: order, kind: :invoice, total_cents: order.total_cents,
          due_on: Date.current + Rails.application.config_for(:shop)[:payment_days].days)
  end

  # Issues a credit note reversing the invoice of a returned order. Returns
  # nil when there is nothing to reverse or it was reversed already.
  def self.issue_credit_note_for(order)
    invoice = order.invoice
    return if invoice.nil? || invoice.credit_note.present?

    issue(order: order, kind: :credit_note, total_cents: -invoice.total_cents, corrected_invoice: invoice)
  end

  def self.issue(order:, kind:, **attributes)
    transaction do
      # One document is numbered at a time; the lock is released at the end
      # of the transaction. Together with the unique index this guarantees a
      # sequence without duplicates and without gaps.
      connection.execute("SELECT pg_advisory_xact_lock(#{NUMBERING_LOCK})")

      year = Date.current.year
      sequence = where(kind: kind, year: year).maximum(:sequence).to_i + 1

      create!(
        order: order, kind: kind, year: year, sequence: sequence,
        number: format("%s-%d-%05d", PREFIXES.fetch(kind.to_s), year, sequence),
        issued_on: Date.current, currency: order.currency,
        supplier: Rails.application.config_for(:shop).to_h.except(:payment_days),
        **attributes
      ).tap { order.invoices.reset }
    end
  end
  private_class_method :issue

  def to_param
    number
  end

  # +1 for an invoice, -1 for a credit note: amounts of the order are
  # multiplied by it when the document is printed.
  def sign
    credit_note? ? -1 : 1
  end

  def currency_object
    Currency.find(currency) || Currency.base
  end
end
