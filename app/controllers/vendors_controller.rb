class VendorsController < ApplicationController
  before_action :require_user, except: [:show, :edit_profile, :update_profile, :directory]
  before_action :require_admin, except: [:new, :create, :show, :edit_profile, :update_profile, :directory]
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
    @vendor = Vendor.find(params[:id])
    @is_vendor_owner = (vendor_logged_in? && current_vendor&.id == @vendor.id) || current_user&.admin?

    vendor_games = Array(@vendor.card_games_list).map { |g| g.to_s.strip.downcase }.reject(&:blank?)

    can_view_requests = (@is_vendor_owner && @vendor.show_on_directory?) || current_user&.admin?

    @matching_requests =
      if can_view_requests && vendor_games.any?
        scope = MarketplaceRequest.active
                                  .includes(:attendee, :vendor)
                                  .where("LOWER(TRIM(game)) IN (?)", vendor_games)

        vendor_ig = @vendor.ig_handle.to_s.delete_prefix("@").strip.downcase
        own_vendor_ids = if vendor_ig.present?
                           Vendor.where(
                             "LOWER(TRIM(REPLACE(COALESCE(ig_handle, ''), '@', ''))) = ?",
                             vendor_ig
                           ).pluck(:id)
                         else
                           [@vendor.id]
                         end
        own_vendor_ids << @vendor.id unless own_vendor_ids.include?(@vendor.id)

        scope = scope.where("vendor_id IS NULL OR vendor_id NOT IN (?)", own_vendor_ids)

        if vendor_ig.present?
          matching_attendee_ids = Attendee.where(
            "LOWER(TRIM(REPLACE(COALESCE(ig_handle, ''), '@', ''))) = ?",
            vendor_ig
          ).pluck(:id)

          if matching_attendee_ids.any?
            scope = scope.where("attendee_id IS NULL OR attendee_id NOT IN (?)", matching_attendee_ids)
          end
        end

        current_member_id = (respond_to?(:current_attendee) && current_attendee&.id) || session[:attendee_id]
        if current_member_id.present?
          scope = scope.where("attendee_id IS NULL OR attendee_id != ?", current_member_id.to_i)
        end

        scope.limit(12)
      else
        MarketplaceRequest.none
      end

    @vendor_history = if @vendor.ig_handle.present?
                        Vendor.includes(:event)
                              .where("LOWER(ig_handle) = ?", @vendor.ig_handle.downcase)
                              .joins(:event)
                              .order("events.date DESC")
                      else
                        [@vendor]
                      end

    qualifying_pacific = @vendor_history.select { |reg| Vendor.qualifying_pacific_show?(reg) }
    @pacific_show_count = qualifying_pacific.size

    is_founding = Vendor.pacific_lighthouse_founding?(@vendor_history)
    @pacific_base_rate = if qualifying_pacific.any?
                           is_founding ? Vendor::PACIFIC_FOUNDING_MAX : Vendor::PACIFIC_MAX_RATE
                         end

    @pacific_common_price = Vendor.effective_pacific_rate(@pacific_base_rate, @pacific_show_count)

    @shows_until_next_drop = if is_founding
                               nil
                             elsif @pacific_show_count < 5
                               5 - @pacific_show_count
                             elsif @pacific_show_count < 10
                               10 - @pacific_show_count
                             elsif @pacific_show_count < 15
                               15 - @pacific_show_count
                             end
  end

  def edit_pin
    @vendor = Vendor.find(params[:id])
  end

  def directory
    opted_in = Vendor.includes(:event)
                     .where(show_on_directory: true)
                     .where("TRIM(ig_handle) != '' AND ig_handle IS NOT NULL")
                     .joins(:event)
                     .order("events.date DESC")

    @directory_vendors = opted_in.group_by { |v| v.ig_handle.strip.downcase }
                                 .map do |_handle, regs|
                                   latest = regs.first
                                   {
                                     vendor: latest,
                                     show_count: regs.size,
                                     upcoming_event: regs.select { |r| r.event.date && r.event.date >= Date.today }
                                                         .min_by { |r| r.event.date }&.event
                                   }
                                 end
                                 .sort_by { |entry| -entry[:show_count] }

    @selected_game = params[:game].to_s.strip
    if @selected_game.present?
      @directory_vendors.select! do |entry|
        entry[:vendor].card_games_list.any? { |g| g.casecmp?(@selected_game) }
      end
    end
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

      # Autopopulate Pacific Lighthouse tier price (if blank or self-signup)
      if @vendor.ig_handle.present?
        if @vendor.price.blank? || @vendor.self_signup?
          tier_price = Vendor.calculated_pacific_price_for(@vendor.ig_handle, @event)
          @vendor.price = tier_price if tier_price.present?
        end

        # Autopopulate existing profile fields from their latest record
        previous = Vendor.where("LOWER(ig_handle) = ?", @vendor.ig_handle)
                         .order(created_at: :desc)
                         .first
        if previous
          PROFILE_FIELD_KEYS.each do |field|
            @vendor[field] = previous[field] if @vendor[field].blank?
          end
        end
      end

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

    if @vendor.destroy
      redirect_to event_path(event), notice: "Vendor was successfully deleted.", status: :see_other
    else
      redirect_to event_path(event), alert: @vendor.errors.full_messages.to_sentence.presence || "Could not delete vendor.", status: :see_other
    end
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

  def update_override_rate
    @vendor = Vendor.find(params[:id])
    raw = params.dig(:vendor, :override_rate).to_s.strip
    new_rate = raw.present? ? raw.to_f : nil

    if new_rate.present? && new_rate < 0
      redirect_to vendors_path, alert: "Override rate cannot be negative."
      return
    end

    Vendor.where("LOWER(ig_handle) = ?", @vendor.ig_handle.to_s.downcase)
          .update_all(override_rate: new_rate)

    if new_rate.present?
      redirect_to vendors_path, notice: "Override rate set to $#{'%.2f' % new_rate} for @#{@vendor.ig_handle}."
    else
      redirect_to vendors_path, notice: "Override cleared for @#{@vendor.ig_handle}. Reverted to computed tier rate."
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
                             .where("LOWER(events.location) LIKE ?", "%lighthouse%")
                             .select("DISTINCT ON (vendors.ig_handle) vendors.*")
                             .order("vendors.ig_handle, vendors.price ASC")
  end

  def normalized_profile_params
    permitted = params.require(:vendor).permit(
      :name,
      :website_url,
      :facebook_url,
      :tiktok_handle,
      :public_email,
      :public_phone,
      :show_on_directory,
      card_games: []
    )

    permitted[:name] = permitted[:name].to_s.strip.presence if permitted.key?(:name)
    permitted[:card_games] = Array(permitted[:card_games]).reject(&:blank?).join(", ")
    permitted
  end

  PROFILE_FIELD_KEYS = %i[
    name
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