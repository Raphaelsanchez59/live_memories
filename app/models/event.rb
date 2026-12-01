class Event < ApplicationRecord
  belongs_to :concert_hall
  has_many :event_artists, dependent: :destroy
  has_many :calendars, dependent: :destroy
  has_many :attendees, through: :calendars, source: :user
  has_many :media, through: :calendars, source: :user
end
