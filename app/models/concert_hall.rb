class ConcertHall < ApplicationRecord
  include PgSearch::Model

  multisearchable against: %i[name address_street address_city address_zip]

  has_many :events, dependent: :destroy
  has_many :reviews, as: :reviewable, dependent: :destroy
  has_many :likes, as: :likeable, dependent: :destroy
end
