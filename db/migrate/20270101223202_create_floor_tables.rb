class CreateFloorTables < ActiveRecord::Migration[7.2]
  def change
    create_table :floor_tables do |t|
      t.references :floor_map, null: false, foreign_key: true
      t.string :label, null: false
      t.decimal :x_pct, precision: 6, scale: 3, null: false
      t.decimal :y_pct, precision: 6, scale: 3, null: false
      t.decimal :width_pct, precision: 6, scale: 3
      t.decimal :height_pct, precision: 6, scale: 3
      t.decimal :price_override, precision: 8, scale: 2
      t.boolean :active, default: true, null: false

      t.timestamps
    end
  end
end