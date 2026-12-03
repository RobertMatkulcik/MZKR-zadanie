class Product < ApplicationRecord
  include Translatable
  include MoneyAttributes

  translates :description

  belongs_to :category

  # Products that were already ordered cannot be deleted; order items keep
  # a reference to them.
  has_many :order_items, dependent: :restrict_with_error
  has_many :product_parameters, dependent: :destroy

  # Prices in the base currency as decimal strings ("279.90"), for forms.
  money_attribute :price
  money_attribute :sale_price, allow_blank: true

  validates :name, presence: true, length: { maximum: 150 }
  validates :brand, length: { maximum: 100 }
  validates :sale_price_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
  validate :sale_price_must_be_lower_than_price

  after_save :sync_parameter_values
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

  def on_sale?
    sale_price_cents.present?
  end

  # What the customer pays (in base currency cents): the sale price if set.
  def current_price_cents
    sale_price_cents || price_cents
  end

  # Values of category parameters keyed by parameter id, e.g. { "3" => "22" }.
  # They are written after the product is saved; a blank value removes the
  # parameter from the product.
  def parameter_values=(values)
    @pending_parameter_values = values.to_h.transform_keys(&:to_s)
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

  private
    def sale_price_must_be_lower_than_price
      return if sale_price_cents.nil? || price_cents.nil? || sale_price_cents < price_cents

      errors.add(:sale_price, :less_than, count: price)
    end

    def sync_parameter_values
      # Values of a previous category make no sense after a category change.
      product_parameters.where.not(category_parameter_id: category.parameter_ids).destroy_all if saved_change_to_category_id?

      return if @pending_parameter_values.nil?

      category.parameters.each do |parameter|
        next unless @pending_parameter_values.key?(parameter.id.to_s)

        value = @pending_parameter_values[parameter.id.to_s].to_s.strip
        record = product_parameters.find_or_initialize_by(category_parameter: parameter)

        if value.empty?
          record.destroy if record.persisted?
        else
          record.update!(value: value)
        end
      end

      @pending_parameter_values = nil
    end
end
