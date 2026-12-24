class AddAllowVendorSignupToEvents < ActiveRecord::Migration[7.2]
  def change
    add_column :events, :allow_vendor_signup, :boolean, default: false, null: false
  end
end
