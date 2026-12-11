# Runs in development, test (bin/ci) and production (demo).
# Jobs run right away during the seeds (artist photos from JamBase, Active Storage purge/analysis):
# with the :async adapter of dev/prod they would run in background threads, lost when the command ends.
# Test keeps its adapter: no artist photo there anyway (no network).
ActiveJob::Base.queue_adapter = :inline unless Rails.env.test?

puts "Nettoyage de la base..."
Draft.destroy_all
Article.destroy_all
Like.destroy_all
Review.destroy_all
Media.destroy_all
Calendar.destroy_all
EventArtist.destroy_all
Event.destroy_all
Artist.destroy_all
ConcertHall.destroy_all
User.destroy_all

# ---------------------------------------------------------------------------
puts "Création des users..."
users = [
  { nickname: "Raphaël",  email: "raph@example.com",    address_street: "1 rue de l'Exemple", address_zip: "59000", address_country: "France",password: "password", address_city: "Lille", admin: true },
  { nickname: "Nathan",   email: "nat@example.com",   address_street: "2 rue de l'Exemple", address_zip: "75001", address_country: "France", address_city: "Paris",password: "password", },
  { nickname: "Louis",   email: "louis@example.com", address_street: "1 rue de l'Exemple", address_zip: "76600", address_country: "France", address_city: "Le Havre", password: "password" },
  { nickname: "Guillaume",  email: "guillaume@example.com",  address_street: "1 rue de l'Exemple", address_zip: "69007", address_country: "France", address_city: "Lyon", admin: true, password: "password" }
]

users = users.map do |data|
  User.create!(data)
end

puts "Création des fans (Faker), pour remplir les concerts les plus suivis..."
fans = Array.new(40) do |i|
  User.create!(
    nickname: Faker::Internet.unique.username(specifier: 5..12),
    email: "fan#{i + 1}@example.com",
    password: "password",
    address_city: Faker::Address.city,
    address_country: "France"
  )
end
all_users = users + fans

puts "Photos de profil des fans (db/seeds/avatar)..."
# Fans only: the team accounts keep their initial and set their own photo from their profile.
# Local files only (no network call in the test env). Each photo is used once. Keep at least as many photos as
# fans: then every fan has one, so the faces of an event page (users/_avatar) are always photos, whatever the
# order of its attendees. Resize new files first (400x400): they are in git.
avatar_files = Dir[Rails.root.join("db/seeds/avatar/*.{jpg,jpeg,png,webp}")].shuffle
fans.zip(avatar_files).each do |fan, path|
  next unless path

  # The fan is already saved: attach uploads the file right away, so the block can close it afterwards
  File.open(path) { |file| fan.avatar.attach(io: file, filename: File.basename(path)) }
end
puts "  ✓ #{avatar_files.size.clamp(0, fans.size)} photos de profil"

# ---------------------------------------------------------------------------
puts "Import des vrais concerts JamBase (db/seeds/jambase_concerts.json)..."
# Real concerts, concert halls and artists only, saved with `bin/rails jambase:export_seeds` (refresh it when
# the concerts are past): no API call here. EventImporter applies the same no-duplicates rules as an import from
# the search page. The concerts marked "moved_to_past" are real ones moved back in time by the export (JamBase only
# gives upcoming concerts): they get the media and the reviews.
jambase_concerts = JSON.parse(File.read(Rails.root.join("db/seeds/jambase_concerts.json")), symbolize_names: true)
jambase_concerts.each do |concert|
  concert[:date] = Date.parse(concert[:date])
  # Tests (bin/ci): no download of the artists' photos (AttachArtistPhotoJob)
  concert[:artists].each { |artist| artist.delete(:image) } if Rails.env.test?
end

# Halls of the concerts written by hand below (raph's past concerts, today's Saez concerts). The Zénith and the
# Aéronef are written like in jambase_concerts.json (same JamBase id): EventImporter finds the existing halls.
zenith_lille = { id: "jambase:63512", name: "Zenith Arena Lille", street: "1 Boulevard des Cités Unies",
                 zip: "59800", city: "Lille", country: "France" }
aeronef = { id: "jambase:64768", name: "L’Aeronef", street: "168 Avenue Willy Brandt",
            zip: "59777", city: "Lille", country: "France" }
black_lab = { id: nil, name: "The Black Lab", street: "8 Rue des Champs",
              zip: "59290", city: "Wasquehal", country: "France" }

# Today's Saez concerts (see "Concerts du jour") take the Zénith and the Aéronef: the JSON concerts of these halls
# today are left out (one concert per hall and per day). The real Saez at the Zénith today, if the JSON has it,
# is kept aside: it becomes the 14:00 demo concert, with its JamBase id.
real_saez = jambase_concerts.find do |concert|
  concert[:date] == Date.current && concert[:venue][:id] == zenith_lille[:id] &&
    concert[:artists].any? { |artist| artist[:name] == "Saez" }
end
jambase_concerts.reject! do |concert|
  concert[:date] == Date.current && [zenith_lille[:id], aeronef[:id]].include?(concert[:venue][:id])
end

events = jambase_concerts.filter_map { |concert| EventImporter.new(concert[:id], concert: concert).call }
upcoming_events, past_events = events.partition { |event| event.date >= Date.current }

# ---------------------------------------------------------------------------
puts "Concerts passés de raph (écrits à la main)..."
# Real concerts the demo account went to (dates, halls and line-ups checked on setlist.fm and the halls' sites),
# written by hand because JamBase only gives upcoming concerts. Fixed dates: they stay past, nothing to refresh.
# One concert per hall and per day: a JSON concert in the same hall on the same day would get these artists,
# so check the dates after a `jambase:export_seeds`.
raph_past_concerts = [
  { date: "2025-11-28", start_time: "19:30", venue: zenith_lille, artists: [{ name: "Gojira", genre: "Metal" }] },
  { date: "2026-01-23", start_time: "20:00", venue: zenith_lille,
    artists: [{ name: "Rilès", genre: "Hip hop rap" }] },
  { date: "2026-07-01", start_time: "20:00", venue: aeronef,
    artists: [{ name: "Julian Marley", genre: "Reggae", headliner: true },
              { name: "Culture", genre: "Reggae" }, { name: "The Congos", genre: "Reggae" }] },
  { date: "2026-09-01", start_time: "20:00", venue: black_lab, artists: [{ name: "Soulfly", genre: "Metal" }] },
  { date: "2026-10-23", start_time: "19:30", venue: zenith_lille, artists: [{ name: "BEN plg", genre: "Hip hop rap" }] }
]
raph_past_events = raph_past_concerts.filter_map do |concert|
  event = EventImporter.new(nil, concert: concert.merge(id: nil, name: nil, date: Date.parse(concert[:date]))).call
  puts "  ✓ #{event.title}, #{event.concert_hall.name} (#{I18n.l(event.date)})"
  event
end
past_events += raph_past_events
soulfly = raph_past_events.find { |event| event.title == "Soulfly" } # the demo's past concert

# ---------------------------------------------------------------------------
puts "Concerts du jour : Saez à 11h (test) et à 14h (démo)..."
# The demo concerts, whatever the day: Saez in Lille today, at 11:00 at the Aéronef (rehearsal) and at 14:00 at
# the Zénith (demo). The camera is open from 1h before the start to 4h after (NowCardHelper, Event::DURATION).
# Date.current uses the app time zone (Paris), like the helper: run the seeds on the demo day.
# The 14:00 one is the real Saez at the Zénith of the JSON (moved from 20:30), when the JSON has it today.
raph = users.first # the demo account
_nathan, louis, guillaume = users.drop(1)
saez_artists = real_saez ? real_saez[:artists] : [{ name: "Saez", genre: "Rock", headliner: true }]
saez_test = EventImporter.new(nil, concert: {
  id: nil, name: nil, date: Date.current, start_time: "11:00", venue: aeronef, artists: saez_artists
}).call
saez_demo_source = real_saez || { id: nil, name: nil, venue: zenith_lille, artists: saez_artists }
saez_demo = EventImporter.new(nil, concert: saez_demo_source.merge(date: Date.current, start_time: "14:00")).call
[saez_test, saez_demo].each do |event|
  puts "  ✓ #{event.title} à #{event.start_time.strftime('%Hh%M')}, #{event.concert_hall.name}"
end

# One concert per day for a user: someone with two concerts the same evening looks wrong (and the "Maintenant"
# card of the home shows only one). attend adds the event to the user's calendar only if their day is free.
busy_days = Hash.new { |hash, user| hash[user] = Set.new }
attend = ->(user, event) { Calendar.create!(user: user, event: event) if busy_days[user].add?(event.date) }
free_on = ->(people, date) { people.reject { |user| busy_days[user].include?(date) } }

# Fans first (the event page shows the faces of the first 5 sign-ups, and every fan has a photo), then the team.
# The test: about 10 people (8 fans, raph, Guillaume). The demo: a full Zénith, about 30 (27 fans, raph, Louis).
test_fans = fans.sample(8)
(test_fans + [raph, guillaume]).each { |user| attend.call(user, saez_test) }
((fans - test_fans).sample(27) + [louis]).each { |user| attend.call(user, saez_demo) }
# raph goes to both (attend allows one concert a day). The navbar shows the first concert of the day that is not
# over: for the demo, raph must leave the 11:00 one, which lasts until 15:00
Calendar.create!(user: raph, event: saez_demo)

# ---------------------------------------------------------------------------
puts "Inscriptions aux concerts à venir (classement « Les plus suivis »)..."
# Decreasing number of attendees (26, 24, 22...): a clear ranking, in a random order of concerts on each seed.
# raph (demo account) follows the 1st and the 3rd (on two different days), to show "Dans mon calendrier" in the list
ranking = upcoming_events.shuffle
raph_picks = ranking.reject { |event| event.date == Date.current }.uniq(&:date).values_at(0, 2).compact
ranking.each_with_index do |event, index|
  count = [26 - (index * 2), 2].max
  attendees = free_on.call(all_users - [raph], event.date).sample(count)
  attendees.unshift(raph) if raph_picks.include?(event)
  attendees.each { |user| attend.call(user, event) }
end

puts "Inscriptions aux concerts passés..."
# raph's own concerts: fans first (the event page shows the faces of the first 5 sign-ups, and every fan has a
# photo), then raph and 0 to 2 other team members. Soulfly (the demo's past concert) is a full club night:
# about 20 people, with 1 or 2 team members
raph_past_events.each do |event|
  fans_count = event == soulfly ? rand(16..18) : rand(6..10)
  team_count = event == soulfly ? rand(1..2) : rand(0..2)
  people = free_on.call(fans, event.date).sample(fans_count) + [raph] +
           free_on.call(users - [raph], event.date).sample(team_count)
  people.each { |user| attend.call(user, event) }
end

# The other past concerts: 2 to 4 team members (raph at least at the first one, for his media) and a few fans
(past_events - raph_past_events).each_with_index do |event, index|
  team = free_on.call(users, event.date).sample(rand(2..4))
  team |= [raph] if index.zero?
  (team + free_on.call(fans, event.date).sample(rand(3..6))).each { |user| attend.call(user, event) }
end

# ---------------------------------------------------------------------------
puts "Création des médias (events passés uniquement)..."

# Every file of db/seeds/images and db/seeds/videos is used ONCE: a photo belongs to one user, two users
# can't have the same one. Add files to these folders to get more media (keep videos small: they are in git).
photo_files = Dir[Rails.root.join("db/seeds/images/*")].shuffle
video_files = Dir[Rails.root.join("db/seeds/videos/*")].shuffle
media = []

# media_type ("image" / "video") is set by Media#set_media_data from the file type
create_medium = lambda do |path, event, user|
  filename = File.basename(path)
  content_type = Marcel::MimeType.for(Pathname.new(path), name: filename)
  kind = content_type.start_with?("video/") ? "Vidéo" : "Photo"

  medium = Media.new(user: user, event: event, name: "#{kind} de #{user.nickname}")
  medium.file.attach(io: File.open(path), filename: filename, content_type: content_type)
  medium.save!

  media << medium
  puts "  ✓ #{medium.name} (#{filename})"
  medium
end

# raph (demo account) gets at least one photo and one video, so the account must be in a past concert
raph_event = past_events.find { |event| event.attendees.include?(raph) }
raph_event ||= past_events.first.tap { |event| Calendar.create!(user: raph, event: event) }
[photo_files.shift, video_files.shift].compact.each { |path| create_medium.call(path, raph_event, raph) }

other_files = (photo_files + video_files).shuffle

# Soulfly (the demo's past concert) gets only its real photos and videos (db/seeds/past_concerts/soulfly), shared
# between attendees like after a real night: raph posts the videos and one photo, other attendees one photo each.
# More than 5 media, so the "Les plus aimés" carousel of the event page shows up (events/show).
is_video = ->(path) { Marcel::MimeType.for(Pathname.new(path), name: File.basename(path)).start_with?("video/") }
soulfly_videos, soulfly_photos = Dir[Rails.root.join("db/seeds/past_concerts/soulfly/*")].sort.partition(&is_video)
soulfly_media = (soulfly_videos + soulfly_photos.first(1)).map { |path| create_medium.call(path, soulfly, raph) }
other_photos = soulfly_photos.drop(1)
soulfly.attendees.where.not(id: raph.id).sample(other_photos.size).zip(other_photos).each do |user, path|
  soulfly_media << create_medium.call(path, soulfly, user)
end

# raph's other own concerts are served first, with 3 media posted by other attendees (the demo shows them)
(raph_past_events - [soulfly]).each do |event|
  event.attendees.where.not(id: raph.id).sample(3).each do |user|
    path = other_files.shift
    create_medium.call(path, event, user) if path
  end
end

# The other files: slots (concert, attendee) taken in turns, one concert after the other, so every past concert
# gets media before one gets a second one. With more files than slots, a user posts several media on one concert
slots_by_event = (past_events - raph_past_events).map do |event|
  event.attendees.to_a.shuffle.map { |user| [event, user] }
end
slots = []
slots_by_event.map(&:size).max.to_i.times do |i|
  slots_by_event.each { |event_slots| slots << event_slots[i] if event_slots[i] }
end

other_files.each_with_index do |path, index|
  event, user = slots[index % slots.size]
  create_medium.call(path, event, user)
end

# ---------------------------------------------------------------------------
puts "Création des reviews..."
comments = [
  "Ambiance incroyable, je recommande !",
  "Son un peu fort mais super soirée.",
  "Meilleur concert de l'année.",
  "Pas mal, la première partie était top.",
  "Un peu déçu, trop court.",
  "Le rappel valait le déplacement à lui seul.",
  "Setlist parfaite, toute la salle chantait."
]
hall_comments = [
  "Super acoustique, on entend bien de partout.",
  "Bar un peu long mais la vue sur la scène est top.",
  "Salle facile d'accès, personnel sympa.",
  "Un peu chaud dans la fosse, mais quelle ambiance !"
]

reviews = []

# Reviews sur les events passés, par quelques users qui y étaient
(past_events - [soulfly]).each do |event|
  event.attendees.sample(4).each do |user|
    reviews << Review.create!(user: user, reviewable: event, rating: rand(3..5), comment: comments.sample)
  end
end

# Soulfly (the demo's past concert): reviews about this concert, by attendees other than raph
soulfly_reviews = [
  [5, "Max Cavalera en grande forme, le pit n'a pas arrêté de la soirée."],
  [5, "Roots Bloody Roots en rappel, toute la salle a sauté. Inoubliable."],
  [5, "Petite salle, son énorme : voir Soulfly d'aussi près, c'est rare."],
  [4, "Zyon à la batterie, une machine. Le Black Lab était en feu."],
  [4, "Mon premier concert de metal, je ne m'attendais pas à une telle ambiance !"],
  [3, "Grosse énergie, mais un peu court à mon goût. Je reviendrai quand même."]
]
soulfly.attendees.where.not(id: raph.id).sample(soulfly_reviews.size).zip(soulfly_reviews) do |user, (rating, comment)|
  reviews << Review.create!(user: user, reviewable: soulfly, rating: rating, comment: comment)
end

# Reviews sur les salles des concerts passés
past_events.map(&:concert_hall).uniq.each do |hall|
  users.sample(2).each do |user|
    reviews << Review.create!(user: user, reviewable: hall, rating: rand(2..5), comment: hall_comments.sample)
  end
end

# Reviews sur quelques médias
media.sample(5).each do |medium|
  reviewer = (users - [medium.user]).sample
  reviews << Review.create!(user: reviewer, reviewable: medium, rating: rand(3..5), comment: comments.sample)
end

# ---------------------------------------------------------------------------
puts "Création des likes..."
likeables = media + reviews
users.each do |user|
  likeables.sample(6).each do |likeable|
    next if likeable.user == user # on ne like pas son propre contenu
    Like.create!(user: user, likeable: likeable)
  end
end

# Soulfly's media: liked by the attendees, a different number of likes for each one (from 3 to almost the whole
# room), like real posts. find_or_create_by!: a team member may have liked it above
soulfly_likers = soulfly.attendees.to_a
like_counts = (3...soulfly_likers.size).to_a.sample(soulfly_media.size)
soulfly_media.zip(like_counts).each do |medium, count|
  (soulfly_likers - [medium.user]).sample(count.to_i).each do |user|
    Like.find_or_create_by!(user: user, likeable: medium)
  end
end

# ---------------------------------------------------------------------------
puts "Création des articles de la newsletter..."
# Written by the admins (only they can publish, see ArticlePolicy). Content in Markdown (rendered by Kramdown).
# Covers reuse the local seed photos (no network call): an article cover is not a user's media.
admins = users.select(&:admin?)
# Real concerts of the seeds: the most recent past one, and the next three upcoming ones
recap = past_events.max_by(&:date)
picks_markdown = upcoming_events.sort_by(&:date).first(3).map do |event|
  "- **#{event.title}** · #{event.concert_hall.name}, #{event.concert_hall.address_city}, " \
    "le #{I18n.l(event.date, format: :long)}"
end.join("\n")
cover_files = Dir[Rails.root.join("db/seeds/images/*")].sort

articles_data = [
  {
    title: "Bienvenue sur Live Memories",
    meta_description: "Live Memories, l'app pour garder et partager les souvenirs de vos concerts.",
    published_at: 20.days.ago,
    content: <<~MARKDOWN
      Un concert, ça passe trop vite. **Live Memories** est né d'une idée simple : garder une trace de ces soirées et les revivre avec ceux qui y étaient.

      ## Ce que vous pouvez faire

      - **Trouver un concert** près de chez vous et l'ajouter à votre calendrier ;
      - **Publier vos photos et vidéos** depuis la salle, pendant ou après le show ;
      - **Noter et commenter** les concerts et les salles ;
      - **Retrouver la communauté** dans le chat de chaque concert.

      Chaque mois, cette newsletter vous raconte les plus belles soirées de la communauté. Bonne lecture !
    MARKDOWN
  },
  {
    title: "5 conseils pour filmer un concert avec son téléphone",
    meta_description: "Son, cadrage, batterie : nos astuces pour rapporter de belles vidéos de concert.",
    published_at: 14.days.ago,
    content: <<~MARKDOWN
      Filmer un concert, c'est facile. Rapporter une vidéo qu'on a envie de revoir, un peu moins. Voici nos astuces.

      1. **Filmez court** : 15 à 30 secondes sur le refrain que vous préférez, pas le concert entier.
      2. **Nettoyez l'objectif** : un coup de t-shirt avant le show, et l'image gagne en netteté.
      3. **Bloquez l'exposition** : appuyez longtemps sur la scène pour éviter que les lumières brûlent l'image.
      4. **Éloignez-vous des enceintes** : le micro du téléphone sature vite près de la scène.
      5. **Pensez aux autres** : bras pas trop haut, et le téléphone rangé pendant les morceaux calmes.

      Et surtout, n'oubliez pas de vivre le moment. La vidéo, c'est le souvenir, pas le concert.
    MARKDOWN
  },
  {
    title: "Retour sur la soirée #{recap.title} à #{recap.concert_hall.address_city}",
    meta_description: "Salle comble et souvenirs partagés : on revient sur un concert dont la communauté parle encore.",
    published_at: 10.days.ago,
    content: <<~MARKDOWN
      Le #{I18n.l(recap.date, format: :long)}, **#{recap.title}** était sur la scène de **#{recap.concert_hall.name}**, à #{recap.concert_hall.address_city}.

      ## Ce qu'en dit la communauté

      > « Ambiance incroyable, je recommande ! »

      Vous avez été nombreux à partager vos photos et vos vidéos de la soirée : retrouvez-les sur la page du concert.

      ## Et la salle ?

      #{recap.concert_hall.name} a encore tenu ses promesses : un bon son et une vue sur la scène depuis tous les coins de la salle.
    MARKDOWN
  },
  {
    title: "Les concerts à ne pas manquer ce mois-ci",
    meta_description: "Notre sélection des prochains concerts à ajouter à votre calendrier.",
    published_at: 5.days.ago,
    content: <<~MARKDOWN
      Notre sélection des prochaines dates. Un clic sur « Ajouter à mon calendrier » et vous ne raterez rien.

      #{picks_markdown}

      Il reste peut-être des places : foncez !
    MARKDOWN
  },
  {
    title: "Festivals d'été : le guide pour bien préparer sa saison",
    meta_description: "Billets, sac, batterie et souvenirs : tout ce qu'il faut savoir avant de partir en festival.",
    published_at: 1.day.ago,
    content: <<~MARKDOWN
      Les premières programmations tombent : c'est le moment de préparer votre été.

      ## Avant de partir

      - Achetez vos billets tôt : les pass week-end partent souvent en quelques jours.
      - Ajoutez les concerts à votre calendrier Live Memories pour ne pas rater vos artistes.

      ## Dans le sac

      - Une batterie externe, pour filmer jusqu'au dernier rappel ;
      - Des bouchons d'oreilles, une gourde et un k-way.

      ## Au retour

      Publiez vos plus belles photos sur la page de chaque concert : elles feront peut-être partie de la prochaine newsletter !
    MARKDOWN
  }
]

articles_data.each_with_index do |data, index|
  article = Article.new(data.merge(user: admins[index % admins.size]))
  cover_path = cover_files[index % cover_files.size]
  article.cover.attach(io: File.open(cover_path), filename: File.basename(cover_path)) if cover_path
  article.save!
  puts "  ✓ #{article.title}"
end

# ---------------------------------------------------------------------------
puts "Terminé !"
puts "#{User.count} users, #{ConcertHall.count} salles, #{Artist.count} artistes, #{Event.count} events"
puts "#{Calendar.count} inscriptions, #{Media.count} médias, #{Review.count} reviews, #{Like.count} likes, #{Article.count} articles"
