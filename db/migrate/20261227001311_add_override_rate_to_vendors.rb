class AddOverrideRateToVendors < ActiveRecord::Migration[7.2]
  def change
    add_column :vendors, :override_rate, :decimal, precision: 8, scale: 2
  end
end
