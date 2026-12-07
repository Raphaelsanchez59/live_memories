namespace :jambase do
  # Saves real concerts in db/seeds/jambase_concerts.json, imported by the seeds without any API call.
  # Concerts and halls to fetch: see JambaseSeedsExport. Run it again when the concerts are past.
  desc "Fetch real upcoming concerts from JamBase and save them for the seeds"
  task export_seeds: :environment do
    export = JambaseSeedsExport.new
    concerts = export.call
    if concerts.empty?
      abort "No concert found: check JAMBASE_API_KEY in .env (see the [JamBase] lines in log/development.log)"
    end

    export.missing.each { |concert| puts "Missing on JamBase: #{concert}" }
    path = Rails.root.join("db/seeds/jambase_concerts.json")
    File.write(path, "#{JSON.pretty_generate(concerts)}\n")
    puts "#{concerts.size} concerts saved in #{path.relative_path_from(Rails.root)}"
  end
end
