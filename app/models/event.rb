class Event < ApplicationRecord
  belongs_to :concert_hall
  has_many :calendars,
  has_many :attendees, through: :calendars, source: :user
  has_many :medias, dependent: :destroy
end
