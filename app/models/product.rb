class Product < ApplicationRecord
  include Translatable

  translates :description

  belongs_to :category

  # Products that were already ordered cannot be deleted; order items keep
  # a reference to them.
  has_many :order_items, dependent: :restrict_with_error
  has_many :product_parameters, dependent: :destroy

  validates :name, presence: true
  validates :price_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :stock, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :alphabetical, -> { order(:brand, :name) }

  # Name including the brand, e.g. "Yamaha Pacifica 112V".
  def full_name
    [ brand, name ].compact_blank.join(" ")
  end

  def in_stock?
    stock.positive?
  end

  # Parameters of the product's category paired with this product's values,
  # in the order defined by the category. Parameters without a value are
  # left out.
  def parameter_list
    values = product_parameters.index_by(&:category_parameter_id)

    category.parameters.filter_map do |parameter|
      value = values[parameter.id]&.value
      [ parameter, value ] if value.present?
    end
  end
end
