class Review < ApplicationRecord
  belongs_to :user
  belongs_to :reviewable, polymorphic: true
  has_many :reviews, as: :reviewable
  has_many :likes, as: :likeable
end
