require 'rails_helper'

RSpec.describe "Show pages", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:hall) { ConcertHall.create!(name: "Le Hangar 42", address_city: "Paris") }
  let(:artist) { Artist.create!(name: "Nova Kid", genre: "Électro") }
  let(:event) { Event.create!(concert_hall: hall, date: Date.new(2026, 12, 24)) }

  before do
    EventArtist.create!(event: event, artist: artist, headliner: true)
    sign_in create(:user)
  end

  it "GET /events/:id shows the lineup and the hall" do
    get event_path(event)
    expect(response).to have_http_status(:ok)
    # Date in the hero chip, e.g. "jeu. 24 déc." (+ the year when it is not the current one)
    expect(response.body).to include("Nova Kid", "Le Hangar 42", I18n.l(event.date, format: "%a %-d %b"))
  end

  it "GET /artists/:id shows the artist and their concerts" do
    get artist_path(artist)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Nova Kid", "Le Hangar 42")
  end

  it "GET /concert_halls/:id shows the hall and its concerts" do
    get concert_hall_path(hall)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Le Hangar 42", "Nova Kid")
  end
end
