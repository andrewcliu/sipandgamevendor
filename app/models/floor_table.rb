class FloorTable < ApplicationRecord
  ORIENTATIONS = %w[vertical horizontal].freeze

  belongs_to :floor_map
  has_many :table_assignments, dependent: :restrict_with_error

  validates :label, :x_pct, :y_pct, presence: true
  validates :x_pct, :y_pct, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }
  validates :orientation, inclusion: { in: ORIENTATIONS }

  def horizontal?
    orientation == "horizontal"
  end

  def vertical?
    orientation == "vertical"
  end
end