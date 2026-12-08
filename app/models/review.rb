class Review < ApplicationRecord
  belongs_to :user
  belongs_to :reviewable, polymorphic: true
  has_many :reviews, as: :reviewable
  has_many :likes, as: :likeable, dependent: :destroy # supprimer le commentaire supprime ses likes

  # Note facultative, de 1 à 5
  validates :rating, inclusion: { in: 1..5, message: "doit être entre 1 et 5" }, allow_nil: true
end
