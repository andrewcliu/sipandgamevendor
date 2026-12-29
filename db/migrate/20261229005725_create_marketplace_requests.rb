class CreateMarketplaceRequests < ActiveRecord::Migration[7.2]
  def change
    create_table :marketplace_requests do |t|
      t.references :attendee, null: false, foreign_key: true
      t.string :request_type, null: false
      t.string :game, null: false
      t.string :title, null: false
      t.text :details
      t.decimal :budget_or_ask, precision: 10, scale: 2
      t.string :area
      t.string :status, null: false, default: "open"
      t.datetime :expires_at, null: false

      t.timestamps
    end

    add_index :marketplace_requests, [:status, :expires_at]
    add_index :marketplace_requests, :request_type
    add_index :marketplace_requests, :game
  end
end