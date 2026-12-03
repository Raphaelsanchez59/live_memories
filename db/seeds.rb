puts "Nettoyage de la base..."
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
users_data = [
  { nickname: "raph",  email: "raph@example.com",  address_city: "Lille", admin: true },
  { nickname: "lea",   email: "lea@example.com",   address_city: "Paris" },
  { nickname: "tom",   email: "tom@example.com",   address_city: "Lyon" },
  { nickname: "ines",  email: "ines@example.com",  address_city: "Nantes" },
  { nickname: "hugo",  email: "hugo@example.com",  address_city: "Bordeaux" },
  { nickname: "louis", email: "louis@example.com", address_city: "Lille", admin: true }
]

users = users_data.map do |data|
  User.create!(
    data.merge(
      password: "password",
      address_street: "1 rue de l'Exemple",
      address_zip: "59000",
      address_country: "France"
    )
  )
end

# ---------------------------------------------------------------------------
puts "Création des salles de concert..."
halls = [
  { name: "La Fabrique Sonore", address_street: "12 rue des Arts",        address_zip: "59000", address_city: "Lille",    phone_number: "03 20 00 00 01" },
  { name: "Le Hangar 42",       address_street: "42 quai de la Loire",    address_zip: "75019", address_city: "Paris",    phone_number: "01 40 00 00 02" },
  { name: "L'Écho",             address_street: "8 avenue des Lumières",  address_zip: "69007", address_city: "Lyon",     phone_number: "04 72 00 00 03" },
  { name: "Le Phare",           address_street: "3 boulevard de l'Océan", address_zip: "44000", address_city: "Nantes",   phone_number: "02 40 00 00 04" }
].map { |data| ConcertHall.create!(data.merge(address_country: "France")) }

# ---------------------------------------------------------------------------
puts "Création des artistes..."
artists = [
  { name: "Les Néons",        genre: "Pop",        bio: "Quatuor pop aux synthés lumineux." },
  { name: "Marée Basse",      genre: "Rock",       bio: "Rock brut venu de la côte atlantique." },
  { name: "Nova Kid",         genre: "Électro",    bio: "Producteur électro aux sets hypnotiques." },
  { name: "Céleste Ray",      genre: "Soul",       bio: "Voix soul chaude et cuivres vintage." },
  { name: "Les Ombres",       genre: "Indie",      bio: "Indie mélancolique en français." },
  { name: "Kilomètre Zéro",   genre: "Rap",        bio: "Duo rap aux textes urbains." }
].map { |data| Artist.create!(data) }

# ---------------------------------------------------------------------------
puts "Création des events..."
# [salle, date, heure de début, [artiste tête d'affiche, premières parties...]]
events_data = [
  [halls[0], Date.today + 10, "20:30", [artists[0], artists[4]]],
  [halls[1], Date.today + 25, "20:00", [artists[1]]],
  [halls[2], Date.today + 40, "21:00", [artists[2], artists[5]]],
  [halls[3], Date.today - 15, "19:30", [artists[3], artists[4]]],
  [halls[0], Date.today - 30, "20:00", [artists[5]]],
  [halls[1], Date.today - 60, "19:00", [artists[0], artists[2], artists[1]]]
]

events = events_data.map do |hall, date, start_time, lineup|
  event = Event.create!(concert_hall: hall, date: date, start_time: start_time)
  lineup.each_with_index do |artist, index|
    EventArtist.create!(event: event, artist: artist, headliner: index.zero?)
  end
  event
end

# ---------------------------------------------------------------------------
puts "Inscriptions des users aux events (calendars)..."
events.each do |event|
  users.sample(rand(2..4)).each do |user|
    Calendar.create!(user: user, event: event)
  end
end

# ---------------------------------------------------------------------------
puts "Création du concert du jour (carte « Aujourd'hui / Maintenant » de la home)..."
# Starts 30 min after the seeds run: the camera opens 1h before the start (NowCardHelper),
# so it is available right away for the demo. Date.current / Time.current use the app time zone (Paris), like the helper.
today_event = Event.create!(
  concert_hall: halls[2],
  date: Date.current,
  start_time: (Time.current + 30.minutes).strftime("%H:%M")
)
EventArtist.create!(event: today_event, artist: artists[1], headliner: true)
EventArtist.create!(event: today_event, artist: artists[4], headliner: false)
# raph (the demo account) and two other users are going
users.first(3).each { |user| Calendar.create!(user: user, event: today_event) }
events << today_event

# ---------------------------------------------------------------------------
# ---------------------------------------------------------------------------
puts "Création des médias (events passés uniquement)..."

IMAGES = [
  { filename: "concert1.jpg", content_type: "image/jpeg" },
  { filename: "concert2.png", content_type: "image/png" },
  { filename: "concert3.png", content_type: "image/png" }
].freeze

past_events = events.select { |event| event.date < Date.today }
media = []

past_events.each do |event|
  event.attendees.each do |user|
    image = IMAGES.sample
    path  = Rails.root.join("db/seeds/images", image[:filename])

    medium = Media.new(
      user: user,
      event: event,
      media_type: "photo",
      name: "Photo de #{user.nickname}",
      duration: nil
    )
    medium.file.attach(io: File.open(path), filename: image[:filename], content_type: image[:content_type])
    medium.save!

    media << medium
    puts "  ✓ #{medium.name} (#{image[:filename]})"
  end
end

# ---------------------------------------------------------------------------
puts "Création des reviews..."
comments = [
  "Ambiance incroyable, je recommande !",
  "Son un peu fort mais super soirée.",
  "Meilleur concert de l'année.",
  "Pas mal, la première partie était top.",
  "Un peu déçu, trop court."
]

reviews = []

# Reviews sur les events passés, par les users qui y étaient
past_events.each do |event|
  event.attendees.each do |user|
    reviews << Review.create!(user: user, reviewable: event, rating: rand(3..5), comment: comments.sample)
  end
end

# Reviews sur les salles
halls.each do |hall|
  users.sample(2).each do |user|
    reviews << Review.create!(user: user, reviewable: hall, rating: rand(2..5), comment: comments.sample)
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

# ---------------------------------------------------------------------------
puts "Terminé !"
puts "#{User.count} users, #{ConcertHall.count} salles, #{Artist.count} artistes, #{Event.count} events"
puts "#{Calendar.count} inscriptions, #{Media.count} médias, #{Review.count} reviews, #{Like.count} likes"
