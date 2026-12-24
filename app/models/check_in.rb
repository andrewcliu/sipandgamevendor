class CheckIn < ApplicationRecord
  belongs_to :attendee
  belongs_to :event

  validates :attendee_id, uniqueness: { scope: :event_id, message: "has already checked into this event" }
end