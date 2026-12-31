class CheckInsController < ApplicationController
  before_action :require_user, only: [:index, :destroy]
  before_action :set_event
  before_action :require_valid_qr_token, only: %i[new create]

  def index
    @check_ins = @event.check_ins.includes(:attendee).order(checked_in_at: :desc)
  end

  def new
    @check_in = @event.check_ins.build
    @checkin_code = params[:checkin_code].presence || params[:code].presence || @event.checkin_code
    @current_attendee = signed_in_attendee
  end

  def create
    @current_attendee = signed_in_attendee
    submitted_code = (params[:checkin_code].presence || params[:code]).to_s.strip.upcase
    if @event.checkin_code.present? && submitted_code != @event.checkin_code.strip.upcase
      @checkin_code = params[:checkin_code].presence || params[:code].presence || @event.checkin_code
      flash.now[:alert] = "Invalid event check-in code."
      render :new, status: :unprocessable_entity
      return
    end

    attendee = resolve_attendee_for_checkin
    unless attendee
      @checkin_code = params[:checkin_code].presence || params[:code].presence || @event.checkin_code
      flash.now[:alert] = "Invalid account or PIN."
      render :new, status: :unprocessable_entity
      return
    end

    @check_in = @event.check_ins.find_or_initialize_by(attendee: attendee)
    if @check_in.persisted?
      flash[:checkin_modal] = {
        status: "warning",
        title: "Already Checked In",
        message: "You're already checked in to #{@event.title}. Thanks for being here!",
        count: attendee.check_ins.count
      }
      redirect_to root_path
      return
    end

    @check_in.checked_in_at ||= Time.current
    if @check_in.save
      session[:attendee_id] = attendee.id
      flash[:checkin_modal] = {
        status: "success",
        title: "Check-In Successful!",
        message: "Thanks for checking in to #{@event.title}! Enjoy the show.",
        count: attendee.check_ins.count
      }
      redirect_to root_path
    else
      @checkin_code = params[:checkin_code].presence || params[:code].presence || @event.checkin_code
      flash.now[:checkin_modal] = {
        status: "danger",
        title: "Check-In Error",
        message: @check_in.errors.full_messages.to_sentence
      }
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

  def signed_in_attendee
    return current_attendee if respond_to?(:current_attendee, true) && current_attendee.present?
    return @attendee_session_attendee if defined?(@attendee_session_attendee)
    return nil if session[:attendee_id].blank?

    @attendee_session_attendee = Attendee.find_by(id: session[:attendee_id])
  end

  def resolve_attendee_for_checkin
    if params[:identifier].blank? && params[:pin].blank?
      return signed_in_attendee if signed_in_attendee.present?
      return nil
    end

    identifier = params[:identifier].to_s.strip.downcase
    pin = params[:pin].to_s
    attendee = find_attendee(identifier)
    return nil unless attendee&.authenticate_pin(pin)

    attendee
  end

  def require_valid_qr_token
    return if respond_to?(:current_user, true) && current_user&.admin?

    token = params[:qr_token].presence || session[:qr_checkin_token]
    payload = verify_qr_token(token)

    if payload && payload["event_id"].to_i == @event.id && payload["exp"].to_i > Time.current.to_i
      session[:qr_checkin_token] = token
    else
      session.delete(:qr_checkin_token)
      flash[:checkin_modal] = {
        status: "danger",
        title: "QR Scan Required",
        message: "Please scan the event QR code at the check-in table to check in."
      }
      redirect_to root_path
    end
  end

  def verify_qr_token(token)
    return nil if token.blank?

    Rails.application.message_verifier(:qr_checkin).verify(token)
  rescue ActiveSupport::MessageVerifier::InvalidSignature, TypeError
    nil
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