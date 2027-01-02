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
  def carmichael
    @carmichael = {
      name: "Sip and Game — Carmichael",
      role: "Boba Café & Gaming Lounge",
      address: "6428-A Fair Oaks Blvd, Carmichael, CA 95608",
      phone: "(916) 545-4038",
      ig_handle: "sipandgame",
      hours: [
        { days: "Monday", time: "Closed" },
        { days: "Tuesday – Friday", time: "2:00 PM – 10:00 PM" },
        { days: "Saturday", time: "11:00 AM – 10:00 PM" },
        { days: "Sunday", time: "11:00 AM – 9:00 PM" }
      ],
      hours_note: "Walk-ins welcome. Hours may vary on holidays — check @sipandgame for updates.",
      description: "Boba first. Game on. Our Carmichael boba café and gaming lounge brings people together over drinks, four 60-inch console TVs, retro arcade play, board games, and trading card play."
    }
  end
  def alameda
    @lifes_sideboard = {
      name: "Life's Sideboard — Alameda",
      role: "East Bay TCG & Gaming Partner",
      address: "Alameda, CA",
      phone: nil,
      ig_handle: "lifessideboard",
      hours: [],
      hours_note: "Check @lifessideboard on Instagram for current hours, events, and updates.",
      description: "Our Alameda-area gaming partner and co-founder of The 5Ten Card Show: bringing trading card play, tournaments, and community events to the East Bay."
    }
  end
  def all_about_sip
  end
  def dashboard
    base_events = current_user&.admin? ? Event.all : Event.where(show_to_non_admins: true)
    @events = Event.includes(
                           :vendors,
                           :check_ins,
                           floor_map: [:floor_tables, { image_attachment: :blob }],
                           table_assignments: :vendor
                         )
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