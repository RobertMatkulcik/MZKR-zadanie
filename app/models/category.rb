class Category < ApplicationRecord
  include Translatable

  translates :name

  has_many :products, dependent: :restrict_with_error
  has_many :parameters, -> { ordered }, class_name: "CategoryParameter", dependent: :destroy, inverse_of: :category

  validates :name_en, presence: true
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
