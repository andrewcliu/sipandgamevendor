class MarketplaceRequest < ApplicationRecord
  belongs_to :attendee, optional: true
  belongs_to :vendor, optional: true

  REQUEST_TYPES = %w[wtb wts].freeze
  GAMES = [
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
    "Dragon Ball Z",
    "Union Arena",
    "Weiss Schwarz",
    "Comics",
    "Other"
  ].freeze
  STATUSES = %w[open fulfilled closed].freeze

  validates :request_type, inclusion: { in: REQUEST_TYPES }
  validates :game, presence: true
  validates :title, presence: true, length: { maximum: 80 }
  validates :status, inclusion: { in: STATUSES }
  validate :must_have_owner

  before_validation :set_defaults, on: :create

  scope :active, -> { where(status: "open").where("expires_at > ?", Time.current).order(created_at: :desc) }

  def poster
    vendor || attendee
  end

  def poster_ig_handle
    poster&.ig_handle.to_s.delete_prefix("@").strip
  end

  def poster_email
    vendor&.public_email.presence || attendee&.email.presence
  end

  def poster_name
    vendor ? (vendor.name&.titleize || "@#{poster_ig_handle}") : attendee&.username
  end

  private

  def set_defaults
    self.status ||= "open"
    self.expires_at ||= 7.days.from_now
  end

  def must_have_owner
    if attendee_id.blank? && vendor_id.blank?
      errors.add(:base, "A request must belong to an attendee or a vendor.")
    end
  end
end