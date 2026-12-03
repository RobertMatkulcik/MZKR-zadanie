# Value of a category parameter for one product, e.g. "22" frets.
class ProductParameter < ApplicationRecord
  belongs_to :product
  belongs_to :category_parameter

  validates :value, presence: true, length: { maximum: 100 }
  validates :category_parameter_id, uniqueness: { scope: :product_id }
  validate :parameter_belongs_to_product_category

  private
    def parameter_belongs_to_product_category
      return if product.nil? || category_parameter.nil?
      return if category_parameter.category_id == product.category_id

      errors.add(:category_parameter, :invalid)
    end
end
