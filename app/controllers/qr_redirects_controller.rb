class QrRedirectsController < ApplicationController
  before_action :require_admin, except: [:show]
  before_action :set_qr_redirect, only: %i[edit update destroy]

  def show
    qr = QrRedirect.find_by("LOWER(slug) = ?", params[:slug].to_s.downcase)

    if qr&.active? && qr.target_url.present?
      qr.increment!(:scan_count)
      session.delete(:qr_checkin_token)
      response.headers["Cache-Control"] = "no-store, no-cache, must-revalidate, private"
      destination = build_destination(qr)
      redirect_to destination, allow_other_host: destination.start_with?("http")
    else
      redirect_to root_path, alert: "Check-in link is not active right now."
    end
  end

  def index
    @qr_redirects = QrRedirect.order(created_at: :desc)
  end

  def new
    @qr_redirect = QrRedirect.new(active: true)
    @events = Event.where("date >= ?", Date.current).order(:date)
  end

  def create
    @qr_redirect = QrRedirect.new(qr_redirect_params)
    if @qr_redirect.save
      redirect_to qr_redirects_path, notice: "QR redirect created."
    else
      @events = Event.where("date >= ?", Date.current).order(:date)
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @events = Event.where("date >= ?", Date.current).order(:date)
  end

  def update
    if @qr_redirect.update(qr_redirect_params)
      redirect_to qr_redirects_path, notice: "QR redirect updated."
    else
      @events = Event.where("date >= ?", Date.current).order(:date)
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @qr_redirect.destroy
    redirect_to qr_redirects_path, notice: "QR redirect deleted.", status: :see_other
  end

  private

  def set_qr_redirect
    @qr_redirect = QrRedirect.find(params[:id])
  end

  def qr_redirect_params
    params.require(:qr_redirect).permit(:slug, :target_url, :active)
  end

  def build_destination(qr)
    uri = URI.parse(qr.target_url.to_s.strip)
    match = uri.path.to_s.match(%r{\A/events/(\d+)/check_ins?(?:/new)?\z})
    return qr.target_url unless match

    event = Event.find_by(id: match[1])
    return qr.target_url unless event

    token = Rails.application.message_verifier(:qr_checkin).generate(
      { event_id: event.id, slug: qr.slug, exp: 24.hours.from_now.to_i }
    )

    query = Rack::Utils.parse_nested_query(uri.query)
    query["qr_token"] = token
    code = event.try(:checkin_code).presence || event.try(:code).presence
    query["checkin_code"] = code if code.present?
    uri.query = query.to_query
    uri.to_s
  rescue URI::InvalidURIError
    qr.target_url
  end

  def require_admin
    return if current_user&.admin?

    redirect_to root_path, alert: "Admin access required."
  end
end