class TableAssignment < ApplicationRecord
  STATUSES = %w[available held reserved paid].freeze

  belongs_to :event
  belongs_to :floor_table
  belongs_to :vendor, optional: true

  validates :status, inclusion: { in: STATUSES }
  validates :floor_table_id, uniqueness: { scope: :event_id }
end