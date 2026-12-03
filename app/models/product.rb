class Product < ApplicationRecord
  include Translatable

  translates :description

  belongs_to :category

  # Products that were already ordered cannot be deleted; order items keep
  # a reference to them.
  has_many :order_items, dependent: :restrict_with_error
  has_many :product_parameters, dependent: :destroy

  PRICE_FORMAT = /\A\d{1,7}(\.\d{1,2})?\z/

  validates :name, presence: true, length: { maximum: 150 }
  validates :brand, length: { maximum: 100 }
  validate :price_must_be_well_formed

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

  # Price in the base currency as a decimal string ("279.90"), for forms.
  def price
    return @price_input if @price_input

    format("%.2f", price_cents / 100.0) if price_cents
  end

  # Accepts "279", "279.9" and "279,90". Anything else leaves the stored
  # price untouched and makes the record invalid.
  def price=(value)
    @price_input = value.to_s.strip
    normalized = @price_input.tr(",", ".")

    self.price_cents = (BigDecimal(normalized) * 100).to_i if normalized.match?(PRICE_FORMAT)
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
    def price_must_be_well_formed
      return if @price_input.nil?

      errors.add(:price, :invalid) unless @price_input.tr(",", ".").match?(PRICE_FORMAT)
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
