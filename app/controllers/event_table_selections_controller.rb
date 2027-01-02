class EventTableSelectionsController < ApplicationController
  before_action :require_vendor_or_admin
  before_action :set_event
  before_action :set_vendor

  def show
    load_map_state
    @selected_table_ids = @event.table_assignments
      .where(vendor_id: @vendor&.id)
      .pluck(:floor_table_id)
  end

  def update
    unless @vendor
      redirect_to event_table_selection_path(@event), alert: "Please select or sign in to a vendor account first."
      return
    end

    selected_ids = Array(params[:floor_table_ids]).reject(&:blank?).map(&:to_i).uniq
    paid_ids = @event.table_assignments.where(vendor_id: @vendor.id, status: "paid").pluck(:floor_table_id)
    effective_ids = (selected_ids | paid_ids).uniq
    max_tables = vendor_table_limit(@event, @vendor)

    if max_tables.present? && effective_ids.size > max_tables
      load_map_state
      @selected_table_ids = selected_ids
      flash.now[:alert] = "You can select up to #{max_tables} #{'table'.pluralize(max_tables)} for this event."
      render :show, status: :unprocessable_entity
      return
    end

    ActiveRecord::Base.transaction do
      @event.table_assignments
        .where(vendor_id: @vendor.id)
        .where.not(floor_table_id: selected_ids)
        .where.not(status: "paid")
        .destroy_all

      TableReservationService.new(
        event: @event,
        vendor: @vendor,
        floor_table_ids: selected_ids,
        status: "held"
      ).call
    end

    redirect_to event_table_selection_path(@event, vendor_id: (current_user&.admin? ? @vendor.id : nil)),
                notice: "Table selection updated."
  rescue TableReservationService::ConflictError => e
    load_map_state
    @selected_table_ids = selected_ids
    flash.now[:alert] = e.message
    render :show, status: :unprocessable_entity
  end

  private

  def vendor_table_limit(event, vendor)
    return nil unless vendor

    signup = find_vendor_signup(event, vendor)
    if signup
      [:tables_count, :num_tables, :table_count, :tables_booked, :total_tables, :tables, :quantity].each do |attr|
        next unless signup.respond_to?(attr)

        value = signup.public_send(attr)
        return value.to_i if value.present? && value.to_i.positive?
      end
    end

    [:total_tables, :tables_count, :table_count, :num_tables].each do |attr|
      next unless vendor.respond_to?(attr)

      value = vendor.public_send(attr)
      return value.to_i if value.present? && value.to_i.positive?
    end

    nil
  end

  def find_vendor_signup(event, vendor)
    if defined?(VendorSignup) && VendorSignup.column_names.include?("event_id")
      scope = VendorSignup.where(event_id: event.id)
      record = scope.find_by(vendor_id: vendor.id) if VendorSignup.column_names.include?("vendor_id")
      return record if record
    end

    if event.respond_to?(:event_vendors)
      record = event.event_vendors.find_by(vendor_id: vendor.id)
      return record if record
    end

    if event.respond_to?(:vendor_signups)
      return event.vendor_signups.find_by(vendor_id: vendor.id)
    end

    nil
  end

  def require_vendor_or_admin
    return if (defined?(vendor_logged_in?) && vendor_logged_in?) || current_user&.admin?

    redirect_to new_vendor_session_path, alert: "Please sign in to select tables."
  end

  def set_event
    @event = Event.includes(:floor_map, table_assignments: :vendor).find(params[:event_id])
  end

  def set_vendor
    requested_vendor_id = params[:vendor_id].presence

    @vendor = if current_user&.admin? && requested_vendor_id.present?
                Vendor.find_by(id: requested_vendor_id)
              elsif defined?(vendor_logged_in?) && vendor_logged_in?
                current_vendor
              elsif current_user&.admin?
                Vendor.find_by(id: requested_vendor_id)
              end
  end

  def load_map_state
    @max_tables = vendor_table_limit(@event, @vendor)

    if @event.floor_map&.image&.attached?
      @floor_tables = @event.floor_map.floor_tables.where(active: true).order(:label, :id)
      assignments = @event.table_assignments.includes(:vendor).to_a
      @assignments_by_table_id = assignments.index_by(&:floor_table_id)
    else
      @floor_tables = []
      @assignments_by_table_id = {}
    end
  end
end