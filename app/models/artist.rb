class Artist < ApplicationRecord
  include PgSearch::Model
  include NameKeyable

  # name_key: PgSearch drops apostrophes ("L'Impératrice" -> "limperatrice"), the key keeps "imperatrice"
  multisearchable against: %i[name name_key genre]

  has_many :event_artists, dependent: :destroy
  has_many :events, through: :event_artists

  validates :name_key, uniqueness: true
  validates :jambase_id, uniqueness: true, allow_nil: true
end
