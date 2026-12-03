namespace :jambase do
  # Saves real upcoming concerts in db/seeds/jambase_concerts.json, imported by the seeds without any API call.
  # Run it again when the concerts are past: bin/rails jambase:export_seeds (1 or 2 API calls per artist)
  desc "Fetch real upcoming concerts from JamBase and save them for the seeds"
  task export_seeds: :environment do
    artists = ["Orelsan", "Superbus", "Magic System", "CHARLIE WINSTON"]
    concerts = artists.flat_map { |name| JambaseClient.search(name, size: 3) }.uniq { |concert| concert[:id] }
    if concerts.empty?
      abort "No concert found: check JAMBASE_API_KEY in .env (see the [JamBase] lines in log/development.log)"
    end

    path = Rails.root.join("db/seeds/jambase_concerts.json")
    File.write(path, "#{JSON.pretty_generate(concerts)}\n")
    puts "#{concerts.size} concerts saved in #{path.relative_path_from(Rails.root)}"
  end
end
