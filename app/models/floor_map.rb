class FloorMap < ApplicationRecord
  has_one_attached :image
  has_many :floor_tables, dependent: :destroy
  has_many :events, dependent: :nullify

  validates :name, presence: true
end