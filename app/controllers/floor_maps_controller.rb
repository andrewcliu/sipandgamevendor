class FloorMapsController < ApplicationController
  before_action :require_user
  before_action :require_admin
  before_action :set_floor_map, only: %i[show edit update destroy]

  def index
    @floor_maps = FloorMap.includes(:floor_tables, :events).with_attached_image.order(created_at: :desc)
  end

  def show
    @floor_tables = @floor_map.floor_tables.order(:label, :id)
    @new_floor_table = @floor_map.floor_tables.build
  end

  def new
    @floor_map = FloorMap.new
  end

  def create
    @floor_map = FloorMap.new(floor_map_params)
    if @floor_map.save
      redirect_to @floor_map, notice: "Floor map created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @floor_map.update(floor_map_params)
      redirect_to @floor_map, notice: "Floor map updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @floor_map.destroy
    redirect_to floor_maps_path, notice: "Floor map deleted.", status: :see_other
  end

  private

  def set_floor_map
    @floor_map = FloorMap.find(params[:id])
  end

  def floor_map_params
    params.require(:floor_map).permit(:name, :location, :width_px, :height_px, :image)
  end
end