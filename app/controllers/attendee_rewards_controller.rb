class AttendeeRewardsController < ApplicationController
  before_action :require_admin, except: [:claim]

  # GET /attendee_rewards
  def index
    @top_attendees = Attendee.top_check_ins(15)
    @rewards = AttendeeReward.includes(:attendee).order(created_at: :desc)
    @pending_count = @rewards.pending.count
    @claimed_count = @rewards.claimed.count

    @reward_batches = @rewards.group_by do |r|
      [r.title, r.reward_type, r.created_at.strftime("%Y-%m-%d %H:%M")]
    end
  end

  # POST /attendee_rewards (notify a single attendee from attendee/show)
  def create
    attendee = Attendee.find(params[:attendee_id])
    expires_at = params[:expires_at].present? ? Time.zone.parse(params[:expires_at]) : nil

    reward = attendee.attendee_rewards.new(
      reward_type: params[:reward_type].presence || "raffle",
      title: params[:title].presence || "Raffle Winner!",
      message: params[:message].presence || "Please claim this reward to confirm you're coming to pick it up.",
      pickup_details: params[:pickup_details].presence,
      status: "pending",
      expires_at: expires_at
    )

    if reward.save
      redirect_back fallback_location: attendee_path(attendee), notice: "Notified #{attendee.ig_handle.presence || attendee.email}."
    else
      redirect_back fallback_location: attendee_path(attendee), alert: reward.errors.full_messages.to_sentence
    end
  end

  # POST /attendee_rewards/create_custom
  def create_custom
    count = params[:count].to_i
    if count <= 0
      return redirect_to attendee_rewards_path, alert: "Enter a valid number of winners."
    end

    mode = params[:selection_mode].presence || "random"
    scope = Attendee.all

    if params[:exclude_pending_winners] == "1"
      pending_ids = AttendeeReward.pending.select(:attendee_id)
      scope = scope.where.not(id: pending_ids)
    end

    if params[:exclude_claimed_winners] == "1"
      claimed_ids = AttendeeReward.claimed.select(:attendee_id)
      scope = scope.where.not(id: claimed_ids)
    end

    if params[:min_check_ins].to_i > 0
      scope = scope.joins(:check_ins)
                   .group("attendees.id")
                   .having("COUNT(check_ins.id) >= ?", params[:min_check_ins].to_i)
    end

    winners =
      case mode
      when "top"
        scope.left_joins(:check_ins)
             .group("attendees.id")
             .order(Arel.sql("COUNT(check_ins.id) DESC, attendees.created_at ASC"))
             .limit(count)
             .to_a
      when "most_recent_check_in"
        scope.joins(:check_ins)
             .group("attendees.id")
             .order(Arel.sql("MAX(check_ins.checked_in_at) DESC"))
             .limit(count)
             .to_a
      when "most_recent_signup"
        scope.order(created_at: :desc)
             .limit(count)
             .to_a
      else
        scope.order(Arel.sql("RANDOM()"))
             .limit(count)
             .to_a
      end

    if winners.empty?
      return redirect_to attendee_rewards_path, alert: "No eligible attendees matched your criteria."
    end

    reward_type =
      case mode
      when "top"
        "top_#{count}"
      when "most_recent_check_in"
        "recent_check_in"
      when "most_recent_signup"
        "recent_signup"
      else
        "raffle"
      end

    title = params[:title].presence || "Raffle Winner!"
    message = params[:message].presence || "You won a prize! Claim below to confirm you're coming."
    pickup_details = params[:pickup_details].presence
    expires_at = params[:expires_at].present? ? Time.zone.parse(params[:expires_at]) : nil

    AttendeeReward.transaction do
      winners.each do |attendee|
        attendee.attendee_rewards.create!(
          reward_type: reward_type,
          title: title,
          message: message,
          pickup_details: pickup_details,
          status: "pending",
          expires_at: expires_at
        )
      end
    end

    redirect_to attendee_rewards_path, notice: "Created and notified #{winners.size} winner(s) (#{mode.humanize})."
  end

  # POST /attendee_rewards/notify_top_15
  def notify_top_15
    title = params[:title].presence || "Top 15 Attendee Perk Winner!"
    message = params[:message].presence || "Congrats on being in the Top 15! Claim below to confirm pickup."
    pickup_details = params[:pickup_details].presence
    expires_at = params[:expires_at].present? ? Time.zone.parse(params[:expires_at]) : nil
    top_attendees = Attendee.top_check_ins(15)

    AttendeeReward.transaction do
      top_attendees.each do |attendee|
        attendee.attendee_rewards.create!(
          reward_type: "top_15",
          title: title,
          message: message,
          pickup_details: pickup_details,
          status: "pending",
          expires_at: expires_at
        )
      end
    end

    redirect_to attendee_rewards_path, notice: "Notified #{top_attendees.size} top attendees."
  end

  # POST /attendee_rewards/draw_random
  def draw_random
    count = params[:count].to_i
    if count <= 0
      return redirect_to attendee_rewards_path, alert: "Enter a valid number of winners."
    end

    scope = Attendee.all

    if params[:exclude_pending_winners] == "1"
      already_won_ids = AttendeeReward.pending.select(:attendee_id)
      scope = scope.where.not(id: already_won_ids)
    end

    if params[:min_check_ins].to_i > 0
      scope = scope.joins(:check_ins)
                   .group("attendees.id")
                   .having("COUNT(check_ins.id) >= ?", params[:min_check_ins].to_i)
    end

    winners = scope.order(Arel.sql("RANDOM()")).limit(count).to_a

    if winners.empty?
      return redirect_to attendee_rewards_path, alert: "No eligible attendees found for this draw."
    end

    title = params[:title].presence || "Raffle Winner!"
    message = params[:message].presence || "You won a raffle prize! Claim below to confirm you're coming."
    pickup_details = params[:pickup_details].presence
    expires_at = params[:expires_at].present? ? Time.zone.parse(params[:expires_at]) : nil

    AttendeeReward.transaction do
      winners.each do |attendee|
        attendee.attendee_rewards.create!(
          reward_type: "raffle",
          title: title,
          message: message,
          pickup_details: pickup_details,
          status: "pending",
          expires_at: expires_at
        )
      end
    end

    redirect_to attendee_rewards_path, notice: "Selected and notified #{winners.size} random winner(s)."
  end

  # PATCH /attendee_rewards/:id/claim
  def claim
    reward = AttendeeReward.find(params[:id])

    unless attendee_logged_in? && current_attendee.id == reward.attendee_id
      return redirect_to root_path, alert: "Not authorized to claim this reward."
    end

    unless reward.claim!
      return redirect_to attendee_path(current_attendee), alert: "This reward has expired."
    end

    redirect_to attendee_path(current_attendee), notice: "Claimed! We've marked you as coming."
  end

  # PATCH /attendee_rewards/:id/expire
  def expire
    reward = AttendeeReward.find(params[:id])
    reward.expire!
    redirect_back fallback_location: attendee_rewards_path, notice: "Marked reward as expired."
  end
  def unexpire
    reward = AttendeeReward.find(params[:id])
    if reward.unexpire!
      redirect_back fallback_location: attendee_rewards_path, notice: "Restored reward to pending."
    else
      redirect_back fallback_location: attendee_rewards_path, alert: "Only expired rewards can be reopened."
    end
  end
  # PATCH /attendee_rewards/:id/toggle_pickup
  def toggle_pickup
    reward = AttendeeReward.find(params[:id])
    reward.toggle_pickup!
    msg = reward.picked_up_at.present? ? "Marked prize as picked up." : "Cleared picked up status."
    redirect_back fallback_location: attendee_rewards_path, notice: msg
  end

  # DELETE /attendee_rewards/:id
  def destroy
    reward = AttendeeReward.find(params[:id])
    reward.destroy
    redirect_back fallback_location: attendee_rewards_path, notice: "Reward notification removed."
  end
end