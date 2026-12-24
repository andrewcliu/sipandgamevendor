class CreateCheckIns < ActiveRecord::Migration[7.2]
  def change
      create_table :check_ins do |t|
        t.references :attendee, null: false, foreign_key: true
        t.references :event, null: false, foreign_key: true
        t.datetime :checked_in_at, null: false, default: -> { "CURRENT_TIMESTAMP" }

        t.timestamps
      end

      # Prevents an attendee from checking into the same show twice
      add_index :check_ins, [:attendee_id, :event_id], unique: true

  end
end
  