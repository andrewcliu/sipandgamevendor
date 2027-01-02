class FloorTablesController < ApplicationController
  before_action :require_user
  before_action :require_admin
  before_action :set_floor_map
  before_action :set_floor_table, only: %i[update destroy]

  def create
    @floor_table = @floor_map.floor_tables.build(floor_table_params)
    if @floor_table.save
      respond_to do |format|
        format.json { render json: table_json(@floor_table), status: :created }
        format.html { redirect_to @floor_map, notice: "Table added." }
      end
    else
      respond_to do |format|
        format.json { render json: { errors: @floor_table.errors.full_messages }, status: :unprocessable_entity }
        format.html { redirect_to @floor_map, alert: @floor_table.errors.full_messages.to_sentence }
      end
    end
  end

  def update
    if @floor_table.update(floor_table_params)
      respond_to do |format|
        format.json { render json: table_json(@floor_table) }
        format.html { redirect_to @floor_map, notice: "Table updated." }
      end
    else
      respond_to do |format|
        format.json { render json: { errors: @floor_table.errors.full_messages }, status: :unprocessable_entity }
        format.html { redirect_to @floor_map, alert: @floor_table.errors.full_messages.to_sentence }
      end
    end
  end

  def destroy
    if @floor_table.destroy
      respond_to do |format|
        format.json { head :no_content }
        format.html { redirect_to @floor_map, notice: "Table removed.", status: :see_other }
      end
    else
      respond_to do |format|
        format.json { render json: { errors: @floor_table.errors.full_messages }, status: :unprocessable_entity }
        format.html { redirect_to @floor_map, alert: @floor_table.errors.full_messages.to_sentence }
      end
    end
  end

  private

  def set_floor_map
    @floor_map = FloorMap.find(params[:floor_map_id])
  end

  def set_floor_table
    @floor_table = @floor_map.floor_tables.find(params[:id])
  end

  def floor_table_params
    params.require(:floor_table).permit(
      :label, :x_pct, :y_pct, :width_pct, :height_pct, :orientation, :price_override, :active
    )
  end

  def table_json(t)
    {
      id: t.id,
      floor_map_id: t.floor_map_id,
      label: t.label,
      x_pct: t.x_pct.to_f,
      y_pct: t.y_pct.to_f,
      width_pct: t.width_pct&.to_f,
      height_pct: t.height_pct&.to_f,
      orientation: t.try(:orientation) || "vertical",
      price_override: t.price_override&.to_f,
      active: t.active
    }
  end
end