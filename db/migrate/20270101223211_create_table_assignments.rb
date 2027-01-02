class CreateTableAssignments < ActiveRecord::Migration[7.2]
  def change
    create_table :table_assignments do |t|
      t.references :event, null: false, foreign_key: true
      t.references :floor_table, null: false, foreign_key: true
      t.references :vendor, foreign_key: true
      t.string :status, default: "available", null: false

      t.timestamps
    end

    add_index :table_assignments, [:event_id, :floor_table_id], unique: true
  end
end