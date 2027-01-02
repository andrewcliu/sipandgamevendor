class AddOrientationToFloorTables < ActiveRecord::Migration[7.2]
  def change
    add_column :floor_tables, :orientation, :string, default: "vertical", null: false
  end
end