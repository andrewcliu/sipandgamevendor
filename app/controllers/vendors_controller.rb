class VendorsController < ApplicationController
  before_action :require_user, except: [:show, :edit_profile, :update_profile]
  before_action :require_admin, except: [:new, :create, :show, :edit_profile, :update_profile]
  before_action :require_vendor_owner_or_admin, only: [:show]
  before_action :require_vendor_login, only: [:edit_profile, :update_profile]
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

  def edit_profile
    @vendor = current_vendor
  end

  def update_profile
    @vendor = current_vendor
    profile_attrs = normalized_profile_params

    if @vendor.update(profile_attrs)
      sync_profile_fields(@vendor, profile_attrs)
      redirect_to vendor_path(@vendor), notice: "Your vendor profile was updated."
    else
      render :edit_profile, status: :unprocessable_entity
    end
  end

  def show
    # @vendor is already loaded by require_vendor_owner_or_admin
    @vendor_history = if @vendor.ig_handle.present?
                        Vendor.includes(:event)
                              .where("LOWER(ig_handle) = ?", @vendor.ig_handle.downcase)
                              .joins(:event)
                              .order("events.date DESC")
                      else
                        [@vendor]
                      end

    # Most common price paid at Pacific Lighthouse (excluding community / free trade night shows)
    pacific_paid_prices = @vendor_history.select do |reg|
      next false unless reg.event && reg.price.to_f > 0

      location = reg.event.location.to_s.downcase
      title    = reg.event.title.to_s.downcase

      location.include?("pacific") &&
        !title.include?("community") &&
        !title.include?("free trade") &&
        !title.include?("trade night")
    end.map { |reg| reg.price.to_f }

    @pacific_common_price = if pacific_paid_prices.any?
                              pacific_paid_prices.tally.max_by { |price, count| [count, price] }.first
                            end
  end

  def edit_pin
    @vendor = Vendor.find(params[:id])
  end

  def update_pin
    @vendor = Vendor.find(params[:id])
    new_pin = params.dig(:vendor, :pin).to_s.strip

    if new_pin.blank?
      flash.now[:alert] = "PIN cannot be blank."
      return render :edit_pin, status: :unprocessable_entity
    end

    if @vendor.ig_handle.present?
      Vendor.where("LOWER(ig_handle) = ?", @vendor.ig_handle.downcase).find_each do |v|
        v.update!(pin: new_pin)
      end
    else
      @vendor.update!(pin: new_pin)
    end

    redirect_to vendors_path, notice: "PIN updated for @#{@vendor.ig_handle}."
  rescue ActiveRecord::RecordInvalid => e
    flash.now[:alert] = e.record.errors.full_messages.to_sentence
    render :edit_pin, status: :unprocessable_entity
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

  # PATCH/PUT /vendors/:id (Admin only)
  def update
    @vendor = Vendor.find(params[:id])

    if @vendor.update(vendor_params)
      sync_profile_fields(@vendor)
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

  def require_vendor_login
    return if current_vendor.present?

    redirect_to new_vendor_session_path, alert: "Please log in as a vendor first."
  end

  def require_vendor_owner_or_admin
    @vendor = Vendor.find(params[:id])
    return if current_user&.admin?

    if current_vendor.present?
      same_handle = current_vendor.ig_handle.present? &&
                    current_vendor.ig_handle.downcase == @vendor.ig_handle.to_s.downcase
      return if current_vendor.id == @vendor.id || same_handle

      redirect_to vendor_path(current_vendor), alert: "You can only view your own vendor profile."
    else
      redirect_to new_vendor_session_path, alert: "Please log in first."
    end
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

  def normalized_profile_params
    permitted = params.require(:vendor).permit(
      :website_url,
      :facebook_url,
      :tiktok_handle,
      :public_email,
      :public_phone,
      :show_on_directory,
      card_games: []
    )

    permitted[:card_games] = Array(permitted[:card_games]).reject(&:blank?).join(", ")
    permitted
  end

  PROFILE_FIELD_KEYS = %i[
    card_games
    website_url
    facebook_url
    tiktok_handle
    public_email
    public_phone
    show_on_directory
  ].freeze

  def sync_profile_fields(vendor, attrs = nil)
    return if vendor.ig_handle.blank?

    fields = vendor.slice(*PROFILE_FIELD_KEYS)
    return if fields.empty?

    Vendor.where("LOWER(ig_handle) = ?", vendor.ig_handle.downcase)
          .where.not(id: vendor.id)
          .update_all(fields)
  end

  def vendor_params
    permitted = params.require(:vendor).permit(
      :name,
      :ig_handle,
      :price,
      :deposit_paid,
      :total_tables,
      :received_payment,
      :notes,
      :event_id,
      :pin,
      :website_url,
      :facebook_url,
      :tiktok_handle,
      :public_email,
      :public_phone,
      :show_on_directory,
      card_games: []
    )
    permitted.delete(:pin) if permitted[:pin].blank?
    permitted[:card_games] = Array(permitted[:card_games]).reject(&:blank?).join(", ") if permitted.key?(:card_games)
    permitted
  end
end