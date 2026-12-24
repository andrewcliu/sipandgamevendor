class Vendor < ApplicationRecord
  belongs_to :event
  before_validation :normalize_attributes
  attr_accessor :self_signup
  before_validation :append_self_signup_note, if: -> { self_signup }
  validates :ig_handle, uniqueness: { scope: :event_id, case_sensitive: false }, allow_blank: true
  validate :event_has_vendor_capacity, on: :create
  validates :ig_handle, uniqueness: { 
    scope: :event_id, 
    message: "is already registered for this event" 
  }


  private
  def event_has_vendor_capacity
    return unless event&.vendor_capacity_reached?

    errors.add(:base, "This event has reached its vendor capacity.")
  end
  def normalize_attributes
    self.ig_handle = ig_handle&.strip&.downcase&.delete("@")
    self.name      = name&.strip
  end
  def append_self_signup_note
    tag = "[Self-signed up]"
    existing = notes.to_s.strip
    return if existing.include?(tag)

    self.notes = existing.present? ? "#{existing} — #{tag}" : tag
  end
end