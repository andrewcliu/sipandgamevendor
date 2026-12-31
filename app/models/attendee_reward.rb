class AttendeeReward < ApplicationRecord
  belongs_to :attendee

  STATUSES = %w[pending claimed expired].freeze

  validates :reward_type, presence: true, format: {
    with: /\A(raffle|custom|top_\d+|recent_check_in|recent_signup)\z/,
    message: "is not a valid reward type"
  }
  validates :status, inclusion: { in: STATUSES }
  validates :title, presence: true

  scope :pending, -> {
    where(status: "pending").where("expires_at IS NULL OR expires_at > ?", Time.current)
  }
  scope :claimed, -> { where(status: "claimed") }
  scope :expired_records, -> {
    where(status: "expired").or(
      where(status: "pending").where("expires_at IS NOT NULL AND expires_at <= ?", Time.current)
    )
  }
  scope :active, -> { where("expires_at IS NULL OR expires_at > ?", Time.current) }

  def effectively_expired?
    status == "expired" || (status == "pending" && expires_at.present? && expires_at <= Time.current)
  end

  def claim!
    return false if effectively_expired?

    update!(status: "claimed", claimed_at: Time.current)
  end

  def expire!
    update!(status: "expired") if status == "pending"
  end

  def unexpire!
    return false unless status == "expired"

    attrs = { status: "pending" }
    attrs[:expires_at] = nil if expires_at.present? && expires_at <= Time.current
    update!(attrs)
  end

  def toggle_pickup!
    update!(picked_up_at: picked_up_at.present? ? nil : Time.current)
  end
end