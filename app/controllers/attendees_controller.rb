class AttendeesController < ApplicationController
  before_action :require_admin, only: [:index, :destroy]
  before_action :require_attendee_owner, only: [:show, :edit, :update, :edit_pin, :update_pin]

  def index
    @attendees = Attendee.includes(:events)
                         .left_joins(:check_ins)
                         .select("attendees.*, COUNT(check_ins.id) AS check_ins_count")
                         .group("attendees.id")
                         .order("check_ins_count DESC, attendees.username ASC")
  end

  def show
    @attendee = Attendee.find(params[:id])
    @check_ins = @attendee.check_ins.includes(:event).order(checked_in_at: :desc)

    logged_in_attendee_id =
      if respond_to?(:current_attendee) && current_attendee.present?
        current_attendee.id
      else
        session[:attendee_id]
      end

    @is_owner = logged_in_attendee_id.present? && logged_in_attendee_id.to_i == @attendee.id

    @can_view_contact = (logged_in_vendor.present? && logged_in_vendor.show_on_directory?) ||
                        (respond_to?(:current_user) && current_user&.admin?)

    @marketplace_requests = if @is_owner
                              @attendee.marketplace_requests.order(created_at: :desc)
                            else
                              @attendee.marketplace_requests.active
                            end
  end

  def new
    @attendee = Attendee.new
  end

  def create
    @attendee = Attendee.new(attendee_params)
    if @attendee.save
      session[:attendee_id] = @attendee.id
      redirect_to @attendee, notice: "Account created."
    else
      render :new, status: :unprocessable_entity
    end
  rescue ActiveRecord::StatementInvalid => e
    handle_vendor_ig_violation(e, :new)
  end

  def edit
  end

  def destroy
    @attendee = Attendee.find(params[:id])
    @attendee.destroy
    redirect_to attendees_path, notice: "Attendee deleted."
  end

  def update
    # Profile edits (username, ig_handle, email) never overwrite the PIN
    if @attendee.update(profile_params)
      redirect_to @attendee, notice: "Profile updated."
    else
      render :edit, status: :unprocessable_entity
    end
  rescue ActiveRecord::StatementInvalid => e
    handle_vendor_ig_violation(e, :edit)
  end

  def edit_pin
  end

  def update_pin
    unless @attendee.authenticate_pin(params[:current_pin].to_s)
      flash.now[:alert] = "Current PIN is incorrect."
      return render :edit_pin, status: :unprocessable_entity
    end

    if @attendee.update(pin_params)
      redirect_to @attendee, notice: "PIN updated."
    else
      render :edit_pin, status: :unprocessable_entity
    end
  end

  private

  def handle_vendor_ig_violation(error, template)
    if error.message.include?("prevent_vendor_ig_handle_on_attendees") ||
       error.message.include?("belongs to a vendor")
      @attendee.errors.add(:ig_handle, "belongs to a vendor account and cannot be used for an attendee.")
      render template, status: :unprocessable_entity
    else
      raise error
    end
  end

  def logged_in_vendor
    @logged_in_vendor ||= if respond_to?(:current_vendor) && current_vendor.present?
                            current_vendor
                          elsif session[:vendor_id].present?
                            Vendor.find_by(id: session[:vendor_id])
                          end
  end

  def require_admin
    return if current_user.present?

    if current_attendee.present?
      redirect_to current_attendee, alert: "You can only view your own profile."
    else
      redirect_to new_attendee_session_path, alert: "Please log in first."
    end
  end

  def require_attendee_owner
    @attendee = Attendee.find(params[:id])
    return if current_user.present? || current_attendee&.id == @attendee.id

    if current_attendee.present?
      redirect_to current_attendee, alert: "You can only view your own profile."
    else
      redirect_to new_attendee_session_path, alert: "Please log in first."
    end
  end

  def attendee_params
    params.require(:attendee).permit(:username, :email, :ig_handle, :pin)
  end

  def profile_params
    params.require(:attendee).permit(:username, :ig_handle, :email)
  end

  def pin_params
    params.require(:attendee).permit(:pin, :pin_confirmation)
  end
end