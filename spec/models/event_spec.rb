require 'rails_helper'

RSpec.describe Event, type: :model do
  describe "#title" do
    let(:hall) { ConcertHall.create!(name: "L'Écho", address_city: "Lyon") }
    let(:event) { Event.create!(concert_hall: hall, date: Date.current) }

    it "lists the artists, headliner first" do
      EventArtist.create!(event: event, artist: Artist.create!(name: "Les Ombres"), headliner: false)
      EventArtist.create!(event: event, artist: Artist.create!(name: "Marée Basse"), headliner: true)

      expect(event.reload.title).to eq("Marée Basse, Les Ombres")
    end

    it "falls back to the concert hall name without artists" do
      expect(event.title).to eq("L'Écho")
    end
  end
end
