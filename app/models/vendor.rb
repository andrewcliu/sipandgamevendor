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
  has_secure_password :pin, validations: false
  before_validation :normalize_ig_handle
  validates :pin,
            length: { in: 4..6 },
            format: { with: /\A\d+\z/, message: "must be 4–6 digits" },
            allow_nil: true

# Blocks login if no PIN has been set yet
  def authenticate_pin(candidate_pin)
    return false if pin_digest.blank? || candidate_pin.blank?

    authenticate_pin_digest = BCrypt::Password.new(pin_digest)
    authenticate_pin_digest == candidate_pin.to_s
  rescue BCrypt::Errors::InvalidHash
    false
  end
  CARD_GAME_OPTIONS = [
    "Pokémon",
    "One Piece",
    "Gundam",
    "Magic: The Gathering",
    "Riftbound",
    "Naruto"
  ].freeze

  def card_games_list
    card_games.to_s.split(",").map(&:strip).reject(&:blank?)
  end
  def pin_set?
    (respond_to?(:pin_digest) && pin_digest.present?) ||
      (respond_to?(:pin) && pin.present?)
  end
  private
  def normalize_ig_handle
    self.ig_handle = ig_handle.to_s.strip.delete_prefix("@").downcase.presence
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