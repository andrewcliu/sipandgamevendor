class EventVendor < ApplicationRecord
  belongs_to :event
  belongs_to :vendor

  after_destroy :release_event_table_assignments

  private

  def release_event_table_assignments
    event.table_assignments.where(vendor_id: vendor_id).destroy_all
  end
end