class StaticController < ApplicationController
  before_action :require_user, only: [:dashboard] 
  def index
    @events = Event.where("date >= ?", Date.current-1.day).order(date: :asc)
  end
  def boba_tea_menu
  end

  def gallery
  end

  def expo
    @events = Event.includes(:vendors)
                 .where("date >= ?", Date.yesterday)
                 .order(date: :asc)
  end

  def expo_sponsor
  end
  def tcg_locations
    @locations = [
      {
        name: "Sip in Game",
        role: "Retail Storefront & Tabletop Gaming Lounge",
        address: "6428-A Fair Oaks Blvd, Carmichael, CA 95608",
        phone: "(916) 545-4038",
        hours: [
          { days: "Mon – Tue", time: "Closed" },
          { days: "Wed – Fri", time: "4:00 PM – 10:00 PM*" },
          { days: "Saturday", time: "11:00 AM – 10:00 PM*" },
          { days: "Sunday", time: "11:00 AM – 9:00 PM*" }
        ],
        hours_note: "*Closing hours may shift depending on TCG event schedules.",
        description: "Boba & tabletop gaming lounge serving the Sacramento area.",
        website_url: "https://sipandgametcg.com",
        website_label: "sipandgametcg.com",
        ig_handle: "sipandgame",
        icon: "bi-cup-straw"
      },
      {
        name: "Life's Sideboard",
        role: "TCG Host Partner",
        address: "1051 Pacific Marina, Alameda, CA",
        phone: nil,
        hours: [
          { days: "Schedule", time: "Event & Pop-Up Hours" }
        ],
        hours_note: nil,
        description: "Our East Bay TCG host partner at Pacific Lighthouse.",
        website_url: nil,
        website_label: nil,
        ig_handle: "lifessideboard",
        icon: "bi-controller"
      }
    ]
  end
  def all_about_sip
  end
  def dashboard
    base_events = current_user&.admin? ? Event.all : Event.where(show_to_non_admins: true)
    @events = Event.includes(:vendors, :check_ins)
                   .where("date >= ?", Date.current)
                   .order(date: :asc)

    @past_events = Event.includes(:vendors, :check_ins)
                        .where("date < ?", Date.current)
                        .order(date: :desc)
    @pending_rewards_count = AttendeeReward.pending.count
    @claimed_rewards_count = AttendeeReward.claimed.count
    @top_attendees_preview = Attendee.top_check_ins(5)
    @qr_redirects = QrRedirect.order(created_at: :desc)
    @checkin_qr = QrRedirect.find_or_initialize_by(slug: "checkin")
  end
end