class Category < ApplicationRecord
  has_many :products, dependent: :restrict_with_error

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: true, format: { with: /\A[a-z0-9]+(-[a-z0-9]+)*\z/ }

  before_validation :generate_slug

  scope :alphabetical, -> { order(:name) }

  def to_param
    slug
  end

  private
    def generate_slug
      self.slug = name.to_s.parameterize if slug.blank?
    end
end
