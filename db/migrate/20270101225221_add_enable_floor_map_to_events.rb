class AddEnableFloorMapToEvents < ActiveRecord::Migration[7.2]
  def change
    add_column :events, :enable_floor_map, :boolean, default: false, null: false
  end
end