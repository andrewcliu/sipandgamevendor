class AddProfileFieldsToVendors < ActiveRecord::Migration[7.2]
  def change
    add_column :vendors, :card_games, :string
    add_column :vendors, :website_url, :string
    add_column :vendors, :facebook_url, :string
    add_column :vendors, :tiktok_handle, :string
    add_column :vendors, :public_email, :string
    add_column :vendors, :public_phone, :string
    add_column :vendors, :show_on_directory, :boolean, default: false, null: false
  end
end
