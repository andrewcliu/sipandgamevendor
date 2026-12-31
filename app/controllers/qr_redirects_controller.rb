class QrRedirectsController < ApplicationController
  before_action :require_admin, except: [:show]
  before_action :set_qr_redirect, only: %i[edit update destroy]

  def show
    qr = QrRedirect.find_by("LOWER(slug) = ?", params[:slug].to_s.downcase)

    if qr&.active? && qr.target_url.present?
      qr.increment!(:scan_count)
      destination = append_event_check_in_code(qr.target_url)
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
  end

  def create
    @qr_redirect = QrRedirect.new(qr_redirect_params)
    if @qr_redirect.save
      redirect_to qr_redirects_path, notice: "QR redirect created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @qr_redirect.update(qr_redirect_params)
      redirect_to qr_redirects_path, notice: "QR redirect updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @qr_redirect.destroy
    redirect_to qr_redirects_path, notice: "QR redirect deleted."
  end

  private

  def set_qr_redirect
    @qr_redirect = QrRedirect.find(params[:id])
  end

  def qr_redirect_params
    params.require(:qr_redirect).permit(:slug, :target_url, :active)
  end

  def append_event_check_in_code(url)
    match = url.match(%r{\A/events/(\d+)/check_ins?(?:/new)?(?:\?|\z)})
    return url unless match

    event = Event.find_by(id: match[1])
    code = event&.try(:check_in_code).presence || event&.try(:code).presence
    return url unless code.present?

    uri = URI.parse(url)
    query = Rack::Utils.parse_nested_query(uri.query)
    return url if query["code"].present?

    query["code"] = code
    uri.query = query.to_query
    uri.to_s
  rescue URI::InvalidURIError
    url
  end

  def require_admin
    return if current_user&.admin?

    redirect_to root_path, alert: "Admin access required."
  end
end