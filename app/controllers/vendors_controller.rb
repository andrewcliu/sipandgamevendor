class VendorsController < ApplicationController
  before_action :require_user
  before_action :require_admin, except: [:new, :create]
  before_action :set_event, only: [:new, :create]
  before_action :authorize_event_for_vendor_creation, only: [:new, :create]
  before_action :ensure_event_has_capacity, only: [:new, :create]

  def index
    @vendor_groups = Vendor.includes(:event)
                           .where("TRIM(ig_handle) != '' AND ig_handle IS NOT NULL")
                           .order("events.date DESC")
                           .group_by { |v| v.ig_handle.strip.downcase }
                           .sort_by { |_handle, registrations| -registrations.size }
                           .to_h
  end

  def new
    @vendor = @event.vendors.build
    load_pacific_vendors
  end

  def edit
    @vendor = Vendor.find(params[:id])
  end

  def show
    @vendor = Vendor.find(params[:id])
  end

  def create
    Vendor.transaction do
      @event.lock!

      if !current_user&.admin? && @event.vendor_capacity_reached?
        redirect_to event_path(@event), alert: "Vendor capacity has been reached for this event."
        return
      end

      @vendor = @event.vendors.build(vendor_params.except(:event_id))
      @vendor.name = @vendor.name&.strip&.downcase
      @vendor.ig_handle = @vendor.ig_handle&.strip&.downcase
      @vendor.self_signup = !current_user&.admin?

      if @vendor.save
        redirect_to event_path(@vendor.event), notice: "Vendor was successfully added."
      else
        load_pacific_vendors
        render :new, status: :unprocessable_entity
      end
    end
  end

  def destroy
    @vendor = Vendor.find(params[:id])
    event = @vendor.event

    @vendor.destroy

    redirect_to event_path(event), notice: "Vendor was successfully deleted.", status: :see_other
  end

  # PATCH/PUT /vendors/:id
  def update
    @vendor = Vendor.find(params[:id])

    if @vendor.update(vendor_params)
      redirect_to event_path(@vendor.event_id), notice: "Vendor details were successfully updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_event
    event_id = params[:event_id] || params.dig(:vendor, :event_id)
    @event = Event.find(event_id)
  end

  def authorize_event_for_vendor_creation
    return if current_user&.admin?
    return if @event.show_to_non_admins?

    redirect_to dashboard_path, alert: "You are not permitted to add vendors to this event."
  end

  def ensure_event_has_capacity
    return if current_user&.admin?
    return unless @event.vendor_capacity_reached?

    redirect_to event_path(@event), alert: "Vendor capacity has been reached for this event."
  end

  def load_pacific_vendors
    @pacific_vendors = Vendor.joins(:event)
                             .where("LOWER(events.location) LIKE ?", "%pacific%")
                             .select("DISTINCT ON (vendors.ig_handle) vendors.*")
                             .order("vendors.ig_handle, vendors.price ASC")
  end

  def vendor_params
    params.require(:vendor).permit(:name, :ig_handle, :deposit_paid, :received_payment, :total_tables, :notes, :price, :event_id)
  end
end