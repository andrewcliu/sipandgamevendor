class AddBasePriceToEvents < ActiveRecord::Migration[7.2]
  def change
    add_column :events, :base_price, :decimal, precision: 8, scale: 2
  end
end
