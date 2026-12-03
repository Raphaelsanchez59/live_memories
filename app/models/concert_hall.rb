class ConcertHall < ApplicationRecord
  include PgSearch::Model
  include NameKeyable

  # name_key: PgSearch drops apostrophes ("L'Écho" -> "lecho"), the key keeps "echo"
  multisearchable against: %i[name name_key address_street address_city address_zip]

  has_many :events, dependent: :destroy
  has_many :reviews, as: :reviewable, dependent: :destroy
  has_many :likes, as: :likeable, dependent: :destroy

  # Two cities can each have a "Zénith": a hall is a duplicate only with the same zip code
  validates :name_key, uniqueness: { scope: :address_zip }
  validates :jambase_id, uniqueness: true, allow_nil: true

  # "120 Boulevard de Rochechouart, 75018 Paris" (the parts we know)
  def address
    [address_street, [address_zip, address_city].compact_blank.join(" ")].compact_blank.join(", ")
  end
end
