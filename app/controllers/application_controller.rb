class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern
  helper_method :current_user, :logged_in?
  helper_method :current_attendee, :attendee_logged_in?
  helper_method :current_vendor, :vendor_logged_in?

  def current_vendor
    return @current_vendor if defined?(@current_vendor)

    @current_vendor = session[:vendor_id] ? Vendor.find_by(id: session[:vendor_id]) : nil
  end

  def vendor_logged_in?
    current_vendor.present?
  end
  private

  def current_user
    @current_user ||= User.find_by(id: session[:user_id]) if session[:user_id]
  end
  def current_attendee
    return @current_attendee if defined?(@current_attendee)
    @current_attendee = Attendee.find_by(id: session[:attendee_id])
  end

  def attendee_logged_in?
    current_attendee.present?
  end
  def logged_in?
    current_user.present?
  end

  def require_user
    unless logged_in?
      redirect_to login_path, alert: "You must be logged in to access this page."
    end
  end
  def require_admin
    require_user
    return if performed?

    unless current_user&.admin?
      redirect_to dashboard_path, alert: "Admin access required."
    end
  end
end
