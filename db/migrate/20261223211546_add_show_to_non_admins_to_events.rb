class AddShowToNonAdminsToEvents < ActiveRecord::Migration[7.2]
  def change
    add_column :events, :show_to_non_admins, :boolean, default: false, null: false
  end
end
