class Customer < ApplicationRecord
  include Account

  # How long a session stays valid without activity.
  SESSION_TIMEOUT = 14.days

  # Orders outlive the account: they are business records.
  has_many :orders, dependent: :nullify
end
