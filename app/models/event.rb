class Event < ApplicationRecord
  include PgSearch::Model

  multisearchable against: %i[artist_names concert_hall_name]

  belongs_to :concert_hall
  has_many :event_artists, dependent: :destroy
  has_many :artists, through: :event_artists
  has_many :calendars, dependent: :destroy
  has_many :attendees, through: :calendars, source: :user
  has_many :medias, dependent: :destroy
  has_many :reviews, as: :reviewable, dependent: :destroy

  def artist_names
    artists.pluck(:name).join(" ")
  end

  def concert_hall_name
    concert_hall.name
  end
end
