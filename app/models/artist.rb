class Artist < ApplicationRecord
  include PgSearch::Model
  include NameKeyable

  # name_key: PgSearch drops apostrophes ("L'Impératrice" -> "limperatrice"), the key keeps "imperatrice"
  multisearchable against: %i[name name_key genre]

  has_many :event_artists, dependent: :destroy
  has_many :events, through: :event_artists

  # Press photo from JamBase, downloaded by AttachArtistPhotoJob when a concert is imported
  has_one_attached :photo

  validates :name_key, uniqueness: true
  validates :jambase_id, uniqueness: true, allow_nil: true
end
