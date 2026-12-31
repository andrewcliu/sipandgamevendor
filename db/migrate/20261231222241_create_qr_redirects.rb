class CreateQrRedirects < ActiveRecord::Migration[7.2]
  def change
    create_table :qr_redirects do |t|
      t.string :slug, null: false
      t.string :target_url, null: false
      t.integer :scan_count, default: 0, null: false
      t.boolean :active, default: true, null: false

      t.timestamps
    end

    add_index :qr_redirects, :slug, unique: true
  end
end