# A product property defined for a whole category, e.g. "Number of frets".
class CategoryParameter < ApplicationRecord
  include Translatable

  translates :name

  belongs_to :category
  has_many :product_parameters, dependent: :destroy

  validates :name_en, presence: true, length: { maximum: 100 }
  validates :name_sk, length: { maximum: 100 }

  scope :ordered, -> { order(:position, :id) }
end
