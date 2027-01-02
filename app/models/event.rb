class Event < ApplicationRecord
  belongs_to :floor_map, optional: true
  has_many :table_assignments, dependent: :destroy
  has_many :check_ins, dependent: :destroy
  has_many :attendees, through: :check_ins
  has_many :vendors, dependent: :destroy
  has_one :event_info, dependent: :destroy
  accepts_nested_attributes_for :event_info, update_only: true
  validates :checkin_code, uniqueness: true, allow_blank: true
  validates :max_vendors, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
  validates :base_price, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true

  def has_floor_map_selection?
    enable_floor_map? && floor_map&.image&.attached?
  end

  def vendor_capacity_reached?
    max_vendors.present? && vendors.count >= max_vendors
  end

  def remaining_vendor_spots
    return nil if max_vendors.blank?

    [max_vendors - vendors.count, 0].max
  end

  def uses_custom_base_price?
    base_price.present?
  end

  # Returns the event's explicit base_price if set,
  # otherwise falls back to the Pacific Lighthouse loyalty rate for the vendor.
  def table_price_for(vendor = nil)
    return base_price if base_price.present?

    pacific_lighthouse_rate_for(vendor)
  end

  private

  def pacific_lighthouse_rate_for(vendor)
    return 80.00 if vendor.nil?
    return 60.00 if vendor.respond_to?(:founding_vendor?) && vendor.founding_vendor?

    shows = vendor.respond_to?(:paid_shows_count) ? vendor.paid_shows_count : 0

    case shows
    when 0..4   then 80.00
    when 5..9   then 75.00
    when 10..14 then 70.00
    else             65.00
    end
  end
end