PgSearch.multisearch_options = {
  using: { tsearch: { prefix: true } },
  # "maree" finds "Marée Basse", "echo" finds "L'Écho" (needs the PostgreSQL unaccent extension, see db/migrate)
  ignoring: :accents
}
