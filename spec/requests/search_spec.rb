require 'rails_helper'

RSpec.describe "Search", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:hall) { ConcertHall.create!(name: "Le Hangar 42", address_city: "Paris") }
  let(:artist) { Artist.create!(name: "Nova Kid", genre: "Électro") }
  let!(:event) { Event.create!(concert_hall: hall, date: Date.new(2026, 12, 24)) }

  before do
    EventArtist.create!(event: event, artist: artist, headliner: true)
    sign_in create(:user)
  end

  it "GET /search finds artists, and events through their artists or hall" do
    get search_path(query: "nova")
    expect(response.body).to include(artist_path(artist), event_path(event))

    get search_path(query: "hangar")
    expect(response.body).to include(concert_hall_path(hall), event_path(event))
  end

  it "GET /search ignores accents and leading articles with an apostrophe" do
    echo = ConcertHall.create!(name: "L'Écho", address_zip: "69007")
    maree = Artist.create!(name: "Marée Basse")

    get search_path(query: "maree")
    expect(response.body).to include(artist_path(maree))

    get search_path(query: "echo")
    expect(response.body).to include(concert_hall_path(echo))
  end

  it "GET /search/suggestions renders suggestions without the layout" do
    get search_suggestions_path(query: "nova")
    expect(response.body).to include("Nova Kid")
    expect(response.body).not_to include("<html")
  end

  it "GET /search/suggestions returns nothing under 3 characters" do
    get search_suggestions_path(query: "no")
    expect(response.body).to include("Aucun résultat")
  end

  context "when the visitor is not signed in" do
    before { sign_out :user }

    it "GET /search lists the matching events" do
      get search_path(query: "nova")
      expect(response).to have_http_status(:ok)
      expect(response.body).to include(event_path(event))
    end

    it "GET /search/suggestions works too" do
      get search_suggestions_path(query: "nova")
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Nova Kid")
    end

    it "GET /events/:id asks to sign in" do
      get event_path(event)
      expect(response).to redirect_to(new_user_session_path)
      expect(flash[:alert]).to eq("Vous devez vous connecter ou créer un compte pour continuer.")
    end
  end
end
