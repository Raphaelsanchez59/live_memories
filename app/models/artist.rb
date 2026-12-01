class Artist < ApplicationRecord
  include PgSearch::Model

  multisearchable against: %i[name genre]

  has_many :event_artists, dependent: :destroy
  has_many :events, through: :event_artists
end
