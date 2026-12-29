class MarketplaceRequest < ApplicationRecord
  belongs_to :attendee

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

  before_validation :set_defaults, on: :create

  scope :active, -> { where(status: "open").where("expires_at > ?", Time.current).order(created_at: :desc) }

  private

  def set_defaults
    self.status ||= "open"
    self.expires_at ||= 7.days.from_now
  end
end