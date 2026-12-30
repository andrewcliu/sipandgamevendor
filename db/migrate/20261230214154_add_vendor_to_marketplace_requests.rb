class AddVendorToMarketplaceRequests < ActiveRecord::Migration[7.2]
  def change
    add_reference :marketplace_requests, :vendor, null: true, foreign_key: true
    change_column_null :marketplace_requests, :attendee_id, true
  end
end
