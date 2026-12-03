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

    it "uses its name (JamBase event name) when it has no artists" do
      event.update!(name: "Orage Mécanique at L'Écho")

      expect(event.title).to eq("Orage Mécanique at L'Écho")
    end

    it "falls back to the concert hall name without artists nor name" do
      expect(event.title).to eq("L'Écho")
    end
  end

  describe "duplicates" do
    let(:hall) { ConcertHall.create!(name: "Le Phare", address_zip: "44000") }

    it "refuses a second concert in the same hall on the same day" do
      Event.create!(concert_hall: hall, date: Date.current)

      expect(Event.new(concert_hall: hall, date: Date.current)).not_to be_valid
    end

    it "refuses two concerts with the same JamBase id" do
      Event.create!(concert_hall: hall, date: Date.current, jambase_id: "jambase:16418832")

      expect(Event.new(concert_hall: hall, date: Date.tomorrow, jambase_id: "jambase:16418832")).not_to be_valid
    end
  end
end
