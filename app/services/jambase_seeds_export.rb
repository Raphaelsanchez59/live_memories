# Fetches the real concerts of the seeds from JamBase (bin/rails jambase:export_seeds saves them in
# db/seeds/jambase_concerts.json). About 30 API calls: 1 per artist, 2 per hall.
#
#   JambaseSeedsExport.new.call # => [{ id: "jambase:16418832", date: ..., venue: {...}, artists: [...] }, ...]
class JambaseSeedsExport
  # Concerts the demo must show: [artist as searched on JamBase, city of the hall, dates (nil: all their dates
  # in that city)]. Listed by #missing when JamBase no longer has them.
  MUST_HAVE = [
    ["Jeanne Cherhal", "Paris", %w[2026-12-10]],
    ["Chelsea Wolfe", "Paris", %w[2026-12-16]],
    ["Véronique Sanson", "Boulogne-Billancourt", %w[2026-12-16 2026-12-17]],
    ["Lio", "Paris", %w[2026-12-17]],
    ["Orelsan", "Paris", nil], # every date at the Accor Arena
    ["Marguerite", "Villeurbanne", %w[2026-12-11]],
    ["Superbus", "Décines-Charpieu", %w[2026-12-17]],
    ["Saez", "Lille", %w[2026-12-11]],
    ["Benjamin Biolay", "Lille", %w[2026-12-12]],
    ["Bigflo & Oli", "Lille", %w[2026-12-15]],
    ["Brodinski", "Nice", %w[2026-12-11]]
  ]
  # More concerts to fill the app: the next 3 concerts in France of these artists (and of the ones above)
  ARTISTS = ["Magic System", "Charlie Winston", "Disiz", "Christophe Maé"]
  # Concert halls in the team's cities (Lille, Paris, Lyon): no artist has these names,
  # so JambaseClient searches them as venues
  HALLS = ["Aéronef", "La Cigale", "Transbordeur", "LDLC Arena", "Halle Tony Garnier"]
  PAST_CONCERTS = 6

  # e.g. ["Lio in Paris 2026-12-17"], filled by #call
  attr_reader :missing

  def initialize
    @missing = []
  end

  def call
    tours = MUST_HAVE.map(&:first).uniq.index_with { |artist| search_artist(artist) }
    wanted = MUST_HAVE.flat_map { |artist, city, dates| find_wanted(tours[artist], artist, city, dates) }
    others = (ARTISTS + HALLS).flat_map { |name| JambaseClient.search(name, size: 3) } +
             tours.values.flat_map { |concerts| concerts.first(3) }
    concerts = (wanted + others).uniq { |concert| concert[:id] }
    move_to_past(concerts - wanted)
    concerts.sort_by { |concert| concert[:date] }
  end

  private

  # The search also returns close names ("Lio" finds "Shaka Lion"): only the concerts of this artist
  def search_artist(artist)
    JambaseClient.search(artist, size: 20).select do |concert|
      concert[:artists].any? { |performer| performer[:name].casecmp?(artist) }
    end
  end

  def find_wanted(tour, artist, city, dates)
    found = tour.select { |concert| concert[:venue][:city] == city }
    found = found.select { |concert| dates.include?(concert[:date].to_s) } if dates
    missing_dates = Array(dates) - found.map { |concert| concert[:date].to_s }
    @missing << "#{artist} in #{city} #{missing_dates.join(', ')}".strip if found.empty? || missing_dates.any?
    found
  end

  # JamBase only gives upcoming concerts, but the demo needs past ones (media and reviews come after a concert).
  # The last concert of a few artists (who still have other upcoming ones) is moved back in time, every 10 days:
  # real artist, hall and start time, but a made-up date. It is no longer JamBase's concert, so it loses its
  # JamBase id and link (a user who imports the real one from the search gets its own event, at the right date).
  # Never one of the MUST_HAVE concerts.
  def move_to_past(concerts)
    tours = concerts.group_by { |concert| concert[:artists].first&.dig(:id) }.values
    tours.filter_map { |tour| tour.last if tour.size > 1 }.first(PAST_CONCERTS).each_with_index do |concert, index|
      concert.merge!(id: nil, url: nil, date: Date.current - ((index + 1) * 10), moved_to_past: true)
    end
  end
end
