class AddCheckinCodeToEvents < ActiveRecord::Migration[7.2]
  def change
    add_column :events, :checkin_code, :string
    add_index :events, :checkin_code, unique: true
  end
end
