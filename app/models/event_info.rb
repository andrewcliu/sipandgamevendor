class EventInfo < ApplicationRecord
  belongs_to :event

  delegate :date, :start_time, :end_time, :title, :location, :address, to: :event

  validates :event_id, uniqueness: true

  def setup_window
    return nil unless setup_time.present?
    return setup_time.strftime("%-I:%M %p") unless start_time.present?

    "#{setup_time.strftime('%-I:%M %p')} – #{start_time.strftime('%-I:%M %p')}"
  end

  def clean_up_window
    return nil unless clean_up_time.present?
    return clean_up_time.strftime("%-I:%M %p") unless end_time.present?

    "#{end_time.strftime('%-I:%M %p')} – #{clean_up_time.strftime('%-I:%M %p')}"
  end
end