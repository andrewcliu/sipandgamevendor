class Attendee < ApplicationRecord
  has_many :marketplace_requests, dependent: :destroy
  has_secure_password :pin # Lets you use attendee.pin= and attendee.authenticate_pin(...)

  has_many :check_ins, dependent: :destroy
  has_many :events, through: :check_ins
  has_many :attendee_rewards, dependent: :destroy

  scope :top_check_ins, ->(limit_count = 15) {
    left_joins(:check_ins)
      .group("attendees.id")
      .select("attendees.*, COUNT(check_ins.id) AS check_ins_count")
      .order(Arel.sql("COUNT(check_ins.id) DESC, attendees.created_at ASC"))
      .limit(limit_count)
  }
  before_validation :normalize_fields

  validates :username, presence: true, uniqueness: { case_sensitive: false }
  validates :ig_handle, uniqueness: { case_sensitive: false, allow_blank: true }
  validates :pin, format: { with: /\A\d{4,6}\z/, message: "must be 4 to 6 digits" }, if: -> { pin.present? }
  validate :ig_handle_or_email_present
  validate :ig_handle_not_used_by_vendor

  generates_token_for :pin_reset, expires_in: 15.minutes do
    pin_digest&.last(10)
  end

  private

  def normalize_fields
    self.username = username&.strip&.downcase
    self.email = email&.strip&.downcase.presence
    self.ig_handle = ig_handle&.strip&.delete_prefix("@")&.strip&.downcase.presence
  end

  def ig_handle_or_email_present
    if ig_handle.blank? && email.blank?
      errors.add(:base, "Please provide an Instagram handle or email")
    end
  end

  def ig_handle_not_used_by_vendor
    return if ig_handle.blank?

    if Vendor.where("LOWER(TRIM(BOTH '@' FROM COALESCE(ig_handle, ''))) = ?", ig_handle).exists?
      errors.add(:ig_handle, "belongs to a vendor account and cannot be used for an attendee. Please DM @sipandgame and create vendor PIN to enter vendor side dashboard.")
    end
  end
end