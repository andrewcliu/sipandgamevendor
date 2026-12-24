class Event < ApplicationRecord
  has_many :check_ins, dependent: :destroy
  has_many :attendees, through: :check_ins

  validates :checkin_code, uniqueness: true, allow_blank: true
  has_many :vendors, dependent: :destroy

  validates :max_vendors, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true

  def vendor_capacity_reached?
    max_vendors.present? && vendors.count >= max_vendors
  end

  def remaining_vendor_spots
    return nil if max_vendors.blank?

    [max_vendors - vendors.count, 0].max
  end
end