class AddCapacityReachedToEvents < ActiveRecord::Migration[7.2]
  def change
    add_column :events, :max_vendors, :integer
  end
end
