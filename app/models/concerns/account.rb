# Behaviour shared by everything a person can log in as (Customer, AdminUser):
# a name, a unique e-mail and a password stored only as a bcrypt digest.
module Account
  extend ActiveSupport::Concern

  included do
    has_secure_password

    normalizes :name, with: ->(value) { value.squish }
    normalizes :email, with: ->(value) { value.strip.downcase }

    validates :name, presence: true, length: { maximum: 100 }
    validates :email, presence: true, uniqueness: true, length: { maximum: 254 },
                      format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }
    validates :password, length: { minimum: 8 }, allow_nil: true
  end
end
