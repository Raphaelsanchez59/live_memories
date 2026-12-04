namespace :jambase do
  # Saves real upcoming concerts in db/seeds/jambase_concerts.json, imported by the seeds without any API call.
  # Run it again when the concerts are past: bin/rails jambase:export_seeds (1 or 2 API calls per artist)
  desc "Fetch real upcoming concerts from JamBase and save them for the seeds"
  task export_seeds: :environment do
    artists = [
      "Orelsan", "Superbus", "Magic System", "Charlie Winston", "Saez", "Disiz", "Bigflo & Oli", "Christophe Maé"
    ]
    # Concert halls in the team's cities (Lille, Paris, Lyon): no artist has these names,
    # so JambaseClient searches them as venues (2 calls each)
    halls = ["Aéronef", "La Cigale", "Transbordeur", "LDLC Arena", "Halle Tony Garnier"]
    concerts = (artists + halls).flat_map { |name| JambaseClient.search(name, size: 3) }
                                .uniq { |concert| concert[:id] }
    if concerts.empty?
      abort "No concert found: check JAMBASE_API_KEY in .env (see the [JamBase] lines in log/development.log)"
    end

    # JamBase only gives upcoming concerts, but the demo needs past ones (media and reviews come after a concert).
    # The last concert of a few artists (who still have other upcoming ones) is moved back in time, every 10 days:
    # real artist, hall and start time, but a made-up date. It is no longer JamBase's concert, so it loses its
    # JamBase id and link (a user who imports the real one from the search gets its own event, at the right date).
    tours = concerts.group_by { |concert| concert[:artists].first&.dig(:id) }.values
    tours.filter_map { |tour| tour.last if tour.size > 1 }.first(6).each_with_index do |concert, index|
      concert.merge!(id: nil, url: nil, date: Date.current - ((index + 1) * 10), moved_to_past: true)
    end

    path = Rails.root.join("db/seeds/jambase_concerts.json")
    File.write(path, "#{JSON.pretty_generate(concerts.sort_by { |concert| concert[:date] })}\n")
    puts "#{concerts.size} concerts saved in #{path.relative_path_from(Rails.root)}"
  end
end
