class User < ApplicationRecord
  # Passwords are stored only as a bcrypt digest.
  has_secure_password

  has_many :orders, dependent: :nullify

  enum :role, { customer: 0, admin: 1 }

  normalizes :name, with: ->(value) { value.squish }
  normalizes :email, with: ->(value) { value.strip.downcase }

  validates :name, presence: true, length: { maximum: 100 }
  validates :email, presence: true, uniqueness: true, length: { maximum: 254 },
                    format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }
  validates :password, length: { minimum: 8 }, allow_nil: true

  # How long a session stays valid without activity. Administrators are
  # logged out much sooner than customers.
  def session_timeout
    admin? ? 30.minutes : 14.days
  end
end
