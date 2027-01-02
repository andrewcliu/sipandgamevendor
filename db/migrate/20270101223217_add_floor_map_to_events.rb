class AddFloorMapToEvents < ActiveRecord::Migration[7.2]
  def change
    add_reference :events, :floor_map, null: true, foreign_key: true
  end
end