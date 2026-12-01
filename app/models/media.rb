class Media < ApplicationRecord
  belongs_to :user
  belongs_to :event
  has_one_attached :file
  has_many :reviews, as: :reviewable
  has_many :likes, as: :likeable
end
