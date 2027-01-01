class CreateEventInfos < ActiveRecord::Migration[7.2]
  def change
    create_table :event_infos do |t|
      t.references :event, index: {:unique=>true}, null: false, foreign_key: true
      t.time :setup_time
      t.time :clean_up_time
      t.text :description
      t.text :load_in_instructions
      t.string :contact_name
      t.string :contact_phone
      t.string :contact_email
      t.string :contact_ig_handle

      t.timestamps
    end
  end
end
