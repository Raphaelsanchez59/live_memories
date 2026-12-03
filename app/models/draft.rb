# Brouillon : une photo prise pendant un concert, à retravailler avant de la publier en souvenir
class Draft < ApplicationRecord
  belongs_to :user
  belongs_to :event

  has_one_attached :photo

  validates :photo, presence: true
end
