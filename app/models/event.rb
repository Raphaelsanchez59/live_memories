class Event < ApplicationRecord
  include PgSearch::Model

  multisearchable against: %i[name artist_names concert_hall_search_text]

  belongs_to :concert_hall
  has_many :event_artists, dependent: :destroy
  has_many :artists, through: :event_artists
  has_many :calendars, dependent: :destroy
  has_many :attendees, through: :calendars, source: :user
  has_many :medias, dependent: :destroy
  has_many :reviews, as: :reviewable, dependent: :destroy
  has_many :messages, dependent: :destroy
  has_many :drafts, dependent: :destroy

  validates :jambase_id, uniqueness: true, allow_nil: true
  # One concert per hall and per day
  validates :date, uniqueness: { scope: :concert_hall_id }, allow_nil: true

  # Text indexed by the search. name_key is added because PgSearch drops apostrophes:
  # "L'Écho" alone becomes "lecho", and "echo" would not find it
  def artist_names
    artists.pluck(:name, :name_key).flatten.compact.join(" ")
  end

  # The hall's city too, so that "Lyon" finds the concerts in Lyon, not only its halls.
  # Refreshed by ConcertHall when its name or city changes
  def concert_hall_search_text
    [concert_hall.name, concert_hall.name_key, concert_hall.address_city].compact.join(" ")
  end

  # Concert of a past day (tonight's concert is not past yet; a concert without a date is still to come).
  # Labels of the calendar button: "Y aller !" / "J'y vais !" before, "J'y étais" after
  def past?
    finished? # terminé = jour passé, ou aujourd'hui plus de 4h après le début (#201)
  end

  # Display name of the concert: its artists, headliner first (e.g. "Marée Basse, Les Ombres"),
  # else its name (JamBase event name, e.g. "Orelsan at Le Dôme"), else the concert hall name
  def title
    names = event_artists.sort_by { |event_artist| event_artist.headliner ? 0 : 1 }.map { |ea| ea.artist.name }
    names.join(", ").presence || name.presence || concert_hall.name
  end

  # Upcoming concerts with the most users who added them to their calendar, the soonest first in case of a tie.
  # Each event gets a virtual attendees_count attribute (COUNT computed by the database in one query)
  def self.most_followed(limit = 5)
    joins(:calendars)
      .where(date: Date.current..)
      .group(:id)
      .select("events.*, COUNT(calendars.id) AS attendees_count")
      .order("attendees_count DESC", :date)
      .limit(limit)
      .includes(:concert_hall, event_artists: :artist)
  end

  def self.spotlight_and_others
    events = includes(:concert_hall, event_artists: :artist).order(:date)

    next_upcoming = events.find { |e| e.date.present? && e.date >= Date.current && !e.finished? }
    last_past = events.reverse.find { |e| e.date.present? && e.finished? }

    spotlight = next_upcoming || last_past || events.first
    others = spotlight ? events.reject { |e| e.id == spotlight.id } : events

    [spotlight, others]
  end

  # Durée estimée d'un concert : on n'a pas d'heure de fin (#201)
  DURATION = 4.hours

  # true quand le concert est terminé : un jour passé, ou aujourd'hui plus de 4h après le début.
  # Sans heure de début, le concert du jour compte jusqu'à minuit.
  def finished?
    return false if date.blank?
    return date < Date.current if date != Date.current || start_time.blank?

    Time.current > Time.zone.parse("#{date} #{start_time.strftime('%H:%M')}") + DURATION
  end

  # Adresse lisible : /events/47-les-neons-les-ombres-lille-2026-12-13 (l'id reste devant, donc Event.find marche toujours)
  def to_param
    return unless persisted? # pas encore enregistré : pas d'adresse (comportement normal de Rails)
    [id, title.to_s.parameterize, concert_hall&.address_city.to_s.parameterize, date&.iso8601].compact_blank.join("-")
  end
end
