class MarketplaceRequestsController < ApplicationController
  before_action :require_attendee, only: %i[new create edit update destroy mark_fulfilled]
  before_action :set_request, only: %i[edit update destroy mark_fulfilled]

  def index
    @can_view_contact = vendor_or_admin?

    @requests = MarketplaceRequest.active
    @requests = @requests.includes(:attendee) if @can_view_contact
    @requests = @requests.where(request_type: params[:type]) if %w[wtb wts].include?(params[:type])
    @requests = @requests.where("LOWER(TRIM(game)) = ?", params[:game].strip.downcase) if params[:game].present?
  end

  def new
    @request = logged_in_attendee.marketplace_requests.build
  end

  def create
    @request = logged_in_attendee.marketplace_requests.build(request_params)
    if @request.save
      redirect_to attendee_path(logged_in_attendee), notice: "Request posted! Vendors can now reach out to you."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @request.update(request_params)
      redirect_to attendee_path(logged_in_attendee), notice: "Request updated."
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

    redirect_to attendee_path(logged_in_attendee), notice: notice_msg
  end

  def destroy
    @request.destroy
    redirect_to attendee_path(logged_in_attendee), notice: "Request removed."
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

  def vendor_or_admin?
    (logged_in_vendor.present? && logged_in_vendor.show_on_directory?) ||
      (respond_to?(:current_user) && current_user&.admin?)
  end

  def set_request
    @request = logged_in_attendee.marketplace_requests.find(params[:id])
  end

  def request_params
    params.require(:marketplace_request).permit(
      :request_type, :game, :title, :details, :budget_or_ask, :area
    )
  end

  def require_attendee
    return if logged_in_attendee.present?
    redirect_to new_attendee_session_path, alert: "Please log in as an attendee to post a request."
  end
end