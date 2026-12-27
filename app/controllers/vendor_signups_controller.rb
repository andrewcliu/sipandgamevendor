class VendorSignupsController < ApplicationController
  before_action :set_event
  before_action :ensure_vendor_signup_open
  before_action :ensure_event_has_capacity

  def new
    @vendor = @event.vendors.build
  end

  def create
    Vendor.transaction do
      @event.lock!

      if @event.vendor_capacity_reached?
        redirect_to root_path, alert: "Vendor spots for #{@event.title} are full."
        return
      end

      @vendor = @event.vendors.build(signup_params)
      @vendor.name = @vendor.name&.strip&.downcase
      @vendor.ig_handle = @vendor.ig_handle&.strip&.downcase
      @vendor.received_payment = false
      @vendor.deposit_paid = 0

      if @vendor.save
        flash[:vendor_signup_success] = {
          name: @vendor.name&.titleize,
          ig_handle: @vendor.ig_handle,
          event_title: @event.title,
          event_date: @event.date&.strftime("%b %-d, %Y")
        }
        redirect_to root_path
      else
        render :new, status: :unprocessable_entity
      end
    end
  end

  private

  def set_event
    @event = Event.find(params[:event_id])
  end

  def ensure_vendor_signup_open
    return if @event.allow_vendor_signup?

    redirect_to root_path, alert: "Vendor sign ups are not open for #{@event.title}."
  end

  def ensure_event_has_capacity
    return unless @event.vendor_capacity_reached?

    redirect_to root_path, alert: "Vendor spots for #{@event.title} are full."
  end

  def signup_params
    params.require(:vendor).permit(:name, :ig_handle, :total_tables, :notes)
  end
end