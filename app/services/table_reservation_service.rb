class TableReservationService
  ConflictError = Class.new(StandardError)

  def initialize(event:, vendor: nil, floor_table_ids:, status: "reserved")
    @event = event
    @vendor = vendor
    @floor_table_ids = Array(floor_table_ids).reject(&:blank?).map(&:to_i).uniq
    @status = status
  end

  def call
    return [] if @floor_table_ids.empty?

    valid_table_ids = @event.floor_map&.floor_tables&.where(active: true, id: @floor_table_ids)&.pluck(:id) || []
    if valid_table_ids.size != @floor_table_ids.size
      raise ConflictError, "One or more selected tables are invalid for this event."
    end

    assignments = []

    ActiveRecord::Base.transaction do
      existing_by_table = TableAssignment
        .where(event_id: @event.id, floor_table_id: valid_table_ids)
        .lock("FOR UPDATE")
        .index_by(&:floor_table_id)

      valid_table_ids.each do |table_id|
        assignment = existing_by_table[table_id]

        if assignment.present?
          if assignment.vendor_id.present? && assignment.vendor_id != @vendor&.id && assignment.status != "available"
            raise ConflictError, "Table #{assignment.floor_table.label} was just claimed by another vendor."
          end
          assignment.update!(vendor: @vendor, status: @status)
        else
          assignment = TableAssignment.create!(
            event: @event,
            floor_table_id: table_id,
            vendor: @vendor,
            status: @status
          )
        end

        assignments << assignment
      end
    end

    assignments
  rescue ActiveRecord::RecordNotUnique
    raise ConflictError, "One or more selected tables were just claimed by another vendor."
  end
end