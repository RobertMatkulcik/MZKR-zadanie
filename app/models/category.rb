class Category < ApplicationRecord
  include Translatable

  translates :name

  has_many :products, dependent: :restrict_with_error
  has_many :parameters, -> { ordered }, class_name: "CategoryParameter", dependent: :destroy, inverse_of: :category

  # Parameters are edited together with the category. A row without a name
  # is ignored when new and has to be removed explicitly when it exists.
  accepts_nested_attributes_for :parameters, allow_destroy: true,
                                reject_if: ->(attributes) { attributes[:id].blank? && attributes[:name_en].blank? }

  validates :name_en, presence: true, length: { maximum: 100 }
  validates :name_sk, length: { maximum: 100 }
  validates :slug, presence: true, uniqueness: true, format: { with: /\A[a-z0-9]+(-[a-z0-9]+)*\z/ }

  before_validation :generate_slug

  scope :alphabetical, -> { order(translated_column(:name)) }

  def to_param
    slug
  end

  private
    def generate_slug
      self.slug = name_en.to_s.parameterize if slug.blank?
    end
end
