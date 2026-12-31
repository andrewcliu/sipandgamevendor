class AddUrlsToMarketplaceRequests < ActiveRecord::Migration[7.2]
  def change
    add_column :marketplace_requests, :url_1, :string
    add_column :marketplace_requests, :url_2, :string
  end
end
