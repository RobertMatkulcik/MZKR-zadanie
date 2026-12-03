class Product < ApplicationRecord
  # Products that were already ordered cannot be deleted; order items keep
  # a reference to them.
  has_many :order_items, dependent: :restrict_with_error

  validates :name, presence: true
  validates :price_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :stock, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :alphabetical, -> { order(:name) }

  def in_stock?
    stock.positive?
  end
end
