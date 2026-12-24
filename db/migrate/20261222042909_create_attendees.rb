class CreateAttendees < ActiveRecord::Migration[7.2]
  def change
    create_table :attendees do |t|
      t.string :username, null: false
      t.string :ig_handle
      t.string :email
      t.string :pin_digest, null: false

      t.timestamps
    end

    add_index :attendees, :username, unique: true
    # Partial unique indexes allow multiple NULLs while preventing duplicate real values
    add_index :attendees, :ig_handle, unique: true, where: "ig_handle IS NOT NULL AND ig_handle != ''"
    add_index :attendees, :email, unique: true, where: "email IS NOT NULL AND email != ''"
  end
end