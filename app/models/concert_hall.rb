class ConcertHall < ApplicationRecord
  include PgSearch::Model
  include NameKeyable

  multisearchable against: %i[name address_street address_city address_zip]

  has_many :events, dependent: :destroy
  has_many :reviews, as: :reviewable, dependent: :destroy
  has_many :likes, as: :likeable, dependent: :destroy

  # Two cities can each have a "Zénith": a hall is a duplicate only with the same zip code
  validates :name_key, uniqueness: { scope: :address_zip }
  validates :jambase_id, uniqueness: true, allow_nil: true
end
