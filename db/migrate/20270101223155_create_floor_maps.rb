class CreateFloorMaps < ActiveRecord::Migration[7.2]
  def change
    create_table :floor_maps do |t|
      t.string :name, null: false
      t.string :location
      t.integer :width_px
      t.integer :height_px

      t.timestamps
    end
  end
end