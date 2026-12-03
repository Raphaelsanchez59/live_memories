require 'rails_helper'

# JambaseClient.find is replaced by a fake concert: no API call
RSpec.describe EventImporter do
  let(:concert) do
    { id: "jambase:16000001", name: "Marée Basse at La Cigale", date: Date.new(2027, 3, 4), start_time: "20:30",
      venue: { id: "jambase:9500001", name: "LA CIGALE", street: "120 Boulevard de Rochechouart", zip: "75018",
               city: "Paris", country: "France" },
      artists: [
        { id: "jambase:50001", name: "Marée Basse", genre: "Rock", headliner: true, image: photo_url },
        { id: "jambase:50002", name: "Les Ombres", genre: "Indie", headliner: false, image: nil }
      ] }
  end

  let(:photo_url) { "https://www.jambase.com/wp-content/uploads/2027/01/maree-basse-1480x832.jpg" }

  before { allow(JambaseClient).to receive(:find).with("jambase:16000001").and_return(concert) }

  def import
    described_class.new("jambase:16000001").call
  end

  it "creates the concert hall, the event and its artists, headliner first" do
    event = import

    expect(event).to have_attributes(jambase_id: "jambase:16000001", date: Date.new(2027, 3, 4))
    expect(event.title).to eq("Marée Basse, Les Ombres")
    expect(event.concert_hall).to have_attributes(jambase_id: "jambase:9500001", name: "LA CIGALE", address_zip: "75018")
    expect(event.event_artists.find_by(headliner: true).artist).to have_attributes(name: "Marée Basse", genre: "Rock")
  end

  it "does not create duplicates when the same concert is imported twice" do
    first = import

    expect { import }.not_to(change { [Event.count, ConcertHall.count, Artist.count, EventArtist.count] })
    expect(import).to eq(first)
  end

  it "reuses a concert hall and an artist we already had under another spelling, and remembers their JamBase ids" do
    hall = ConcertHall.create!(name: "La Cigale", address_zip: "75018")
    artist = Artist.create!(name: "MAREE BASSE")

    expect { import }.to change(Artist, :count).by(1) # only "Les Ombres"
    expect(ConcertHall.count).to eq(1)
    expect(hall.reload.jambase_id).to eq("jambase:9500001")
    expect(artist.reload.jambase_id).to eq("jambase:50001")
  end

  it "reuses a concert we already had in the same hall on the same day, without a second headliner" do
    hall = ConcertHall.create!(name: "La Cigale", address_zip: "75018")
    event = Event.create!(concert_hall: hall, date: Date.new(2027, 3, 4))
    EventArtist.create!(event: event, artist: Artist.create!(name: "Nova Kid"), headliner: true)

    expect(import).to eq(event)
    expect(event.reload.jambase_id).to eq("jambase:16000001")
    expect(event.event_artists.where(headliner: true).count).to eq(1)
  end

  it "downloads in the background the photo of the artists who have one" do
    expect { import }.to have_enqueued_job(AttachArtistPhotoJob).with(kind_of(Integer), photo_url).exactly(:once)
  end

  it "does not download a photo again for an artist who already has one" do
    artist = Artist.create!(name: "Marée Basse")
    artist.photo.attach(io: file_fixture("artist.png").open, filename: "artist.png", content_type: "image/png")

    expect { import }.not_to have_enqueued_job(AttachArtistPhotoJob)
  end

  it "imports a concert already fetched (seeds) without calling the API" do
    event = described_class.new("jambase:16000001", concert: concert).call

    expect(event.title).to eq("Marée Basse, Les Ombres")
    expect(JambaseClient).not_to have_received(:find)
  end

  it "returns nil when JamBase does not know the concert" do
    allow(JambaseClient).to receive(:find).with("jambase:16000001").and_return(nil)

    expect(import).to be_nil
  end
end
