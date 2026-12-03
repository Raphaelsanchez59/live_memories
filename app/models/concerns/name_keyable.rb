# Shared by Artist and ConcertHall to detect duplicates whose names are written differently.
#
# Before each validation, a normalized copy of `name` is stored in the `name_key` column:
#   "L'Olympia", "l'olympia", "Olympia"  -> "olympia"
#   "Céleste Ray", "CELESTE RAY"         -> "celeste ray"
# A unique index on `name_key` (see db/schema.rb) then stops a second record with the "same" name.
module NameKeyable
  extend ActiveSupport::Concern

  # Leading article to drop ("L'Écho" and "Écho" are the same hall)
  LEADING_ARTICLE = /\A(the|le|la|les|l) /

  # The normalization rule, also usable without a record (e.g. when importing from JamBase)
  def self.key_for(name)
    key = I18n.transliterate(name.to_s).downcase          # "L'Écho" -> "l'echo"
    key = key.gsub(/[^a-z0-9]+/, " ").strip               # -> "l echo"
    key = key.sub(LEADING_ARTICLE, "")                     # -> "echo"
    key.presence || name.to_s.downcase.strip.presence      # names with no latin letters: keep them as is
  end

  included do
    before_validation { self.name_key = NameKeyable.key_for(name) }

    validates :name, presence: true

    # Artist.same_name_as("l'olympia") finds the record named "Olympia"
    scope :same_name_as, ->(name) { where(name_key: NameKeyable.key_for(name)) }
  end
end
