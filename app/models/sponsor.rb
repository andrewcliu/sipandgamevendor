class Sponsor < ApplicationRecord
  before_validation :normalize_attributes

  validates :company_name, :representative_name, :email, presence: true
  validates :email,
            format: { with: URI::MailTo::EMAIL_REGEXP },
            uniqueness: { case_sensitive: false, message: "has already submitted a sponsorship inquiry" }
  validates :company_name,
            uniqueness: { case_sensitive: false, message: "has already been registered as a sponsor" }

  private

  def normalize_attributes
    self.email               = email.to_s.strip.downcase.presence
    self.company_name        = company_name.to_s.strip.presence
    self.representative_name = representative_name.to_s.strip.presence
  end
end