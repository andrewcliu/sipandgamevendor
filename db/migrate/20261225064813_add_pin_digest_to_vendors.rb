class AddPinDigestToVendors < ActiveRecord::Migration[7.2]
  def change
    add_column :vendors, :pin_digest, :string
  end
end
