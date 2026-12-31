class QrRedirect < ApplicationRecord
  validates :slug, presence: true, uniqueness: { case_sensitive: false },
                   format: { with: /\A[a-z0-9\-_]+\z/, message: "only allows lowercase letters, numbers, dashes, and underscores" }
  validates :target_url, presence: true

  before_validation :normalize_fields

  def active?
    active
  end

  private

  def normalize_fields
    self.slug = slug.to_s.strip.downcase if slug.present?
    self.target_url = target_url.to_s.strip if target_url.present?
  end
end