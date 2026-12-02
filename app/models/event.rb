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
  has_many :messages, dependent: :destroy

  def artist_names
    artists.pluck(:name).join(" ")
  end

  def concert_hall_name
    concert_hall.name
  end

  # Display name of the concert (there is no title column): its artists, headliner first
  # e.g. "Marée Basse, Les Ombres" — falls back to the concert hall name when there is no artist yet
  def title
    names = event_artists.sort_by { |event_artist| event_artist.headliner ? 0 : 1 }.map { |ea| ea.artist.name }
    names.join(", ").presence || concert_hall.name
  end

  def self.spotlight_and_others
    events = includes(:concert_hall, event_artists: :artist).order(:date)

    next_upcoming = events.find { |e| e.date.present? && e.date >= Date.current }
    last_past = events.reverse.find { |e| e.date.present? && e.date < Date.current }

    spotlight = next_upcoming || last_past || events.first
    others = spotlight ? events.reject { |e| e.id == spotlight.id } : events

    [spotlight, others]
  end
end
