class CreateAttendeeRewards < ActiveRecord::Migration[7.2]
  def change
    create_table :attendee_rewards do |t|
      t.references :attendee, null: false, foreign_key: true
      t.string :reward_type, null: false, default: "raffle"
      t.string :title, null: false
      t.text :message
      t.string :pickup_details
      t.string :status, null: false, default: "pending"
      t.datetime :claimed_at
      t.datetime :expires_at

      t.timestamps
    end

    add_index :attendee_rewards, [:attendee_id, :status]
  end
end