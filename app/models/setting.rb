# One stored setting (see ShopSettings for how they are interpreted).
class Setting < ApplicationRecord
  validates :key, presence: true, uniqueness: true
end
