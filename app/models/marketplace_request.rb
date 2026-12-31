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
    "Crafts",
    "Other"
  ].freeze
  STATUSES = %w[open fulfilled closed].freeze

  validates :request_type, inclusion: { in: REQUEST_TYPES }
  validates :game, presence: true
  validates :title, presence: true, length: { maximum: 80 }
  validates :status, inclusion: { in: STATUSES }
  validate :must_have_owner
  validate :valid_url_formats

  before_validation :set_defaults, on: :create
  before_validation :normalize_urls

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

  def urls
    [url_1, url_2].compact_blank
  end

  private

  def set_defaults
    self.status ||= "open"
    self.expires_at ||= 7.days.from_now
  end

  def normalize_urls
    %i[url_1 url_2].each do |attr|
      value = self[attr].to_s.strip
      self[attr] = if value.blank?
        nil
      elsif value.match?(/\Ahttps?:\/\//i)
        value
      else
        "https://#{value}"
      end
    end
  end

  def valid_url_formats
    %i[url_1 url_2].each do |attr|
      value = self[attr]
      next if value.blank?

      uri = URI.parse(value)
      errors.add(attr, "must be a valid URL") unless uri.is_a?(URI::HTTP) && uri.host.present?
    rescue URI::InvalidURIError
      errors.add(attr, "must be a valid URL")
    end
  end

  def must_have_owner
    if attendee_id.blank? && vendor_id.blank?
      errors.add(:base, "A request must belong to an attendee or a vendor.")
    end
  end
end