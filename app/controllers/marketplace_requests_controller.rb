class MarketplaceRequestsController < ApplicationController
  before_action :require_poster, only: %i[new create edit update destroy mark_fulfilled]
  before_action :set_request, only: %i[edit update destroy mark_fulfilled]

  def index
    @can_view_contact = vendor_or_admin?

    @requests = MarketplaceRequest.active
    @requests = @requests.includes(:attendee, :vendor) if @can_view_contact
    @requests = @requests.where(request_type: params[:type]) if %w[wtb wts].include?(params[:type])
    @requests = @requests.where("LOWER(TRIM(game)) = ?", params[:game].strip.downcase) if params[:game].present?
  end

  def show
    @request = MarketplaceRequest.includes(:attendee, :vendor).find(params[:id])
    @can_view_contact = vendor_or_admin? || owns_request?(@request)
  end

  def new
    @request = active_poster.marketplace_requests.build
  end

  def create
    @request = active_poster.marketplace_requests.build(request_params)
    if @request.save
      redirect_to poster_redirect_path, notice: "Request posted! Vendors can now reach out to you."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @request.update(request_params)
      redirect_to poster_redirect_path, notice: "Request updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def mark_fulfilled
    if @request.status == "fulfilled"
      @request.update(status: "open")
      notice_msg = "Request reopened."
    else
      @request.update(status: "fulfilled")
      notice_msg = "Marked as fulfilled."
    end

    redirect_to poster_redirect_path, notice: notice_msg
  end

  def destroy
    @request.destroy
    redirect_to poster_redirect_path, notice: "Request removed."
  end

  private

  def logged_in_attendee
    @logged_in_attendee ||= if respond_to?(:current_attendee) && current_attendee.present?
                              current_attendee
                            elsif session[:attendee_id].present?
                              Attendee.find_by(id: session[:attendee_id])
                            end
  end

  def logged_in_vendor
    @logged_in_vendor ||= if respond_to?(:current_vendor) && current_vendor.present?
                            current_vendor
                          elsif session[:vendor_id].present?
                            Vendor.find_by(id: session[:vendor_id])
                          end
  end

  def public_vendor?
    logged_in_vendor.present? && logged_in_vendor.show_on_directory?
  end

  def active_poster
    return logged_in_attendee if logged_in_attendee.present?
    return logged_in_vendor if public_vendor?

    nil
  end

  def vendor_or_admin?
    public_vendor? || (respond_to?(:current_user) && current_user&.admin?)
  end

  def owns_request?(req)
    (logged_in_attendee.present? && req.attendee_id == logged_in_attendee.id) ||
      (public_vendor? && req.vendor_id == logged_in_vendor.id)
  end

  def poster_redirect_path
    if logged_in_attendee.present?
      attendee_path(logged_in_attendee)
    elsif logged_in_vendor.present?
      vendor_path(logged_in_vendor)
    else
      marketplace_requests_path
    end
  end

  def set_request
    @request = active_poster.marketplace_requests.find(params[:id])
  end

  def request_params
    params.require(:marketplace_request).permit(
      :request_type, :game, :title, :details, :budget_or_ask, :area, :url_1, :url_2
    )
  end

  def require_poster
    return if active_poster.present?

    redirect_to marketplace_requests_path,
                alert: "Please log in as an attendee or a vendor with a public profile to post a request."
  end
end