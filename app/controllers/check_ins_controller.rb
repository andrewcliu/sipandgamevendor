class CheckInsController < ApplicationController
  before_action :require_user, only: [:index, :destroy]
  before_action :set_event

  def index
    @check_ins = @event.check_ins.includes(:attendee).order(checked_in_at: :desc)
  end

  def new
    @check_in = @event.check_ins.build
  end

  def create
    submitted_code = params[:checkin_code].to_s.strip.upcase
    if @event.checkin_code.present? && submitted_code != @event.checkin_code.strip.upcase
      flash.now[:alert] = "Invalid event check-in code."
      render :new, status: :unprocessable_entity
      return
    end

    identifier = params[:identifier].to_s.strip.downcase
    pin = params[:pin].to_s

    attendee = find_attendee(identifier)
    unless attendee&.authenticate_pin(pin)
      flash.now[:alert] = "Invalid account or PIN."
      render :new, status: :unprocessable_entity
      return
    end

    @check_in = @event.check_ins.find_or_initialize_by(attendee: attendee)
    if @check_in.persisted?
      redirect_to root_path, notice: "You're already checked in to #{@event.title}."
      return
    end

    @check_in.checked_in_at ||= Time.current
    if @check_in.save
      session[:attendee_id] = attendee.id
      redirect_to root_path, notice: "Checked in to #{@event.title}! Total check-ins: #{attendee.check_ins.count}."
    else
      flash.now[:alert] = @check_in.errors.full_messages.to_sentence
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    @check_in = @event.check_ins.find(params[:id])
    @check_in.destroy
    redirect_to event_check_ins_path(@event), notice: "Check-in removed.", status: :see_other
  end

  private

  def set_event
    @event = Event.find(params[:event_id])
  end

  def find_attendee(identifier)
    return nil if identifier.blank?

    handle = identifier.delete_prefix("@")
    Attendee.where(
      "LOWER(username) = :q OR LOWER(email) = :q OR LOWER(REPLACE(ig_handle, '@', '')) = :h",
      q: identifier,
      h: handle
    ).first
  end
end