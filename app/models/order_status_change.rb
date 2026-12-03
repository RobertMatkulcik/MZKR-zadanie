# One entry of an order's timeline: the order was created or moved from one
# status to another.
class OrderStatusChange < ApplicationRecord
  belongs_to :order
  belongs_to :admin_user, optional: true

  enum :from_status, Order.statuses, prefix: :from
  enum :to_status, Order.statuses, prefix: :to

  scope :chronological, -> { order(:created_at, :id) }
end
