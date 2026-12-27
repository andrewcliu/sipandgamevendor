class Vendor < ApplicationRecord
  belongs_to :event

  before_validation :normalize_attributes
  before_validation :normalize_ig_handle
  before_validation :autopopulate_pacific_price, on: :create
  before_validation :append_self_signup_note, if: -> { self_signup }
  before_save :normalize_urls

  attr_accessor :self_signup

  validates :ig_handle, uniqueness: { scope: :event_id, case_sensitive: false }, allow_blank: true
  validates :ig_handle, uniqueness: {
    scope: :event_id,
    message: "is already registered for this event"
  }
  validate :event_has_vendor_capacity, on: :create

  has_secure_password :pin, validations: false
  validates :pin,
            length: { in: 4..6 },
            format: { with: /\A\d+\z/, message: "must be 4–6 digits" },
            allow_nil: true

  CARD_GAME_OPTIONS = [
    "Pokémon",
    "One Piece",
    "Gundam",
    "Magic: The Gathering",
    "Riftbound",
    "Naruto",
    "Yu-Gi-Oh!",
    "Lorcana",
    "Digimon",
    "Sports",
    "Union Arena",
    "Weiss Schwarz"
  ].freeze

  PACIFIC_MAX_RATE           = 80.0
  PACIFIC_FLOOR_RATE         = 65.0
  PACIFIC_FOUNDING_MAX       = 60.0
  PACIFIC_FOUNDING_MIN_COUNT = 3

  # Blocks login if no PIN has been set yet
  def authenticate_pin(candidate_pin)
    return false if pin_digest.blank? || candidate_pin.blank?

    authenticate_pin_digest = BCrypt::Password.new(pin_digest)
    authenticate_pin_digest == candidate_pin.to_s
  rescue BCrypt::Errors::InvalidHash
    false
  end

  def card_games_list
    card_games.to_s.split(",").map(&:strip).reject(&:blank?)
  end

  def pin_set?
    (respond_to?(:pin_digest) && pin_digest.present?) ||
      (respond_to?(:pin) && pin.present?)
  end
# Returns the manually set override rate if present on any record for this IG handle
  def self.override_rate_for(vendor_rows)
    Array(vendor_rows).find { |r| r.override_rate.present? }&.override_rate
  end

  def self.calculated_pacific_price_for(ig_handle, event)
    return nil if ig_handle.blank? || !pacific_lighthouse_event?(event)

    history = Vendor.includes(:event)
                    .where("LOWER(ig_handle) = ?", ig_handle.strip.downcase)
                    .joins(:event)

    manual_rate = override_rate_for(history)
    return manual_rate.to_f if manual_rate.present?

    qualifying = history.select { |reg| qualifying_pacific_show?(reg) }
    return PACIFIC_MAX_RATE if qualifying.empty?

    is_founding = pacific_lighthouse_founding?(history)
    base_rate   = is_founding ? PACIFIC_FOUNDING_MAX : PACIFIC_MAX_RATE

    effective_pacific_rate(base_rate, qualifying.size)
  end
  # True only when the target event is at Pacific Lighthouse (used to apply tier pricing on signup)
  def self.pacific_lighthouse_event?(event)
    event.present? && event.location.to_s.downcase.include?("lighthouse")
  end

  # Every show counts toward the 5 / 10 / 15 tier milestone (including community/free/trade nights)
  def self.qualifying_pacific_show?(vendor_row)
    vendor_row.event.present?
  end

  # Founding $60 status only applies with > 3 historical $60 Pacific Lighthouse rows
  def self.pacific_lighthouse_founding?(vendor_rows)
    founding_count = Array(vendor_rows).count do |reg|
      reg.event&.location.to_s.downcase.include?("lighthouse") &&
        reg.price.to_f == PACIFIC_FOUNDING_MAX
    end

    founding_count > PACIFIC_FOUNDING_MIN_COUNT
  end

  # Founding $60 vendors stay at $60; everyone else steps $80 -> $75 -> $70 -> $65 (floor)
  def self.effective_pacific_rate(base_rate, qualifying_show_count)
    rate = base_rate.to_f
    return PACIFIC_FOUNDING_MAX if rate == PACIFIC_FOUNDING_MAX

    count = qualifying_show_count.to_i
    tier_rate = if count >= 15
                  65.0
                elsif count >= 10
                  70.0
                elsif count >= 5
                  75.0
                else
                  PACIFIC_MAX_RATE
                end

    [tier_rate, PACIFIC_FLOOR_RATE].max
  end

  def self.calculated_pacific_price_for(ig_handle, event)
    return nil if ig_handle.blank? || !pacific_lighthouse_event?(event)

    history = Vendor.includes(:event)
                    .where("LOWER(ig_handle) = ?", ig_handle.strip.downcase)
                    .joins(:event)

    manual_rate = override_rate_for(history)
    return manual_rate.to_f if manual_rate.present?

    qualifying = history.select { |reg| qualifying_pacific_show?(reg) }
    return PACIFIC_MAX_RATE if qualifying.empty?

    is_founding = pacific_lighthouse_founding?(history)
    base_rate   = is_founding ? PACIFIC_FOUNDING_MAX : PACIFIC_MAX_RATE

    effective_pacific_rate(base_rate, qualifying.size)
  end

  private

  def autopopulate_pacific_price
    return if event.blank? || ig_handle.blank?

    history = Vendor.where("LOWER(ig_handle) = ?", ig_handle.strip.downcase)
    manual_rate = Vendor.override_rate_for(history)

    # Carry the override_rate forward onto the new signup record
    self.override_rate = manual_rate if override_rate.blank? && manual_rate.present?

    return unless Vendor.pacific_lighthouse_event?(event)

    # On self-signup (or when price isn't explicitly entered), override rate always wins
    if self_signup || price.blank? || price.to_f <= 0
      self.price = Vendor.calculated_pacific_price_for(ig_handle, event) || PACIFIC_MAX_RATE
    end
  end
  def normalize_ig_handle
    self.ig_handle = ig_handle.to_s.strip.delete_prefix("@").downcase.presence
  end

  def normalize_urls
    %i[website_url facebook_url].each do |attr|
      val = self[attr].to_s.strip
      next if val.blank?

      self[attr] = val.match?(/\Ahttps?:\/\//i) ? val : "https://#{val}"
    end
  end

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