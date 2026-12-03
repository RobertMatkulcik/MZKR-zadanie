# Back office account. Administrators cannot register; they are created by
# the seed (or from the console).
class AdminUser < ApplicationRecord
  include Account

  # Administrators are logged out much sooner than customers.
  SESSION_TIMEOUT = 30.minutes
end
