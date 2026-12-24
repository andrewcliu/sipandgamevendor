class AddShowVendorsToEvents < ActiveRecord::Migration[7.2]
  def change
    add_column :events, :show_vendors, :boolean, default: false, null: false
  end
end
