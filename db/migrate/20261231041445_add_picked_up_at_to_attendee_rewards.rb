class AddPickedUpAtToAttendeeRewards < ActiveRecord::Migration[7.2]
  def change
    add_column :attendee_rewards, :picked_up_at, :datetime
    add_index :attendee_rewards, :expires_at unless index_exists?(:attendee_rewards, :expires_at)
    add_index :attendee_rewards, :picked_up_at
  end
end