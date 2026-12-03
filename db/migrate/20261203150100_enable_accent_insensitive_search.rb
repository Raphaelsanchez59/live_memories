# Search ignores accents and apostrophes ("maree" finds "Marée Basse", "echo" finds "L'Écho"):
# - unaccent: PostgreSQL extension used by PgSearch's ignoring: :accents (config/initializers/pg_search.rb)
# - the search documents now also contain name_key (PgSearch drops apostrophes: "L'Écho" became "lecho"):
#   rebuild the existing ones
class EnableAccentInsensitiveSearch < ActiveRecord::Migration[8.1]
  def up
    enable_extension "unaccent"
    [Artist, ConcertHall, Event].each { |model| PgSearch::Multisearch.rebuild(model) }
  end

  def down
    disable_extension "unaccent"
  end
end
