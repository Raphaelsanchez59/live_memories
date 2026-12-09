require 'rails_helper'

RSpec.describe "Search", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:hall) { ConcertHall.create!(name: "Le Hangar 42", address_city: "Paris") }
  let(:artist) { Artist.create!(name: "Nova Kid", genre: "Électro") }
  let!(:event) { Event.create!(concert_hall: hall, date: Date.new(2026, 12, 24)) }

  # Never call the real API (dotenv also loads .env in tests): no JamBase concert by default
  let(:jambase_concerts) { [] }

  before do
    allow(JambaseClient).to receive(:search).and_return(jambase_concerts)
    EventArtist.create!(event: event, artist: artist, headliner: true)
    sign_in create(:user)
  end

  it "GET /search finds artists, and events through their artists or hall" do
    get search_path(query: "nova")
    expect(response.body).to include(artist_path(artist), event_path(event))

    get search_path(query: "hangar")
    expect(response.body).to include(concert_hall_path(hall), event_path(event))
  end

  it "GET /search finds the concerts of a city, not only its halls" do
    lyon = ConcertHall.create!(name: "Halle Tony Garnier", address_city: "Lyon", address_zip: "69007")
    concert = Event.create!(concert_hall: lyon, date: Date.current + 10)

    get search_path(query: "lyon")

    expect(response.body).to include(concert_hall_path(lyon), event_path(concert))
    expect(response.body).not_to include(event_path(event))
  end

  it "finds the concerts with the new city when their hall moves" do
    hall.update!(address_city: "Marseille")

    get search_path(query: "marseille")

    expect(response.body).to include(event_path(event))
  end

  it "GET /search keeps past concerts in the results, in a past group" do
    past = Event.create!(concert_hall: hall, date: Date.current - 30)

    get search_path(query: "hangar")

    expect(response.body).to include(event_path(past), event_path(event))
    expect(response.body.scan("explore-day--past").size).to eq(1)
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

  # The links contain "&", escaped in the HTML
  def html_path(path)
    ERB::Util.html_escape(path)
  end

  it "GET /search/suggestions says it searches Live Memories only, with a button for other concerts" do
    get search_suggestions_path(query: "nova")

    expect(response.body).to include("Sur Live Memories", "Nova Kid", "Chercher d'autres concerts")
    expect(response.body).to include(html_path(search_path(query: "nova", external: 1)))
  end

  it "GET /search/suggestions keeps the button for other concerts when nothing is in the database" do
    get search_suggestions_path(query: "maree")

    expect(response.body).to include("Aucun résultat pour", html_path(search_path(query: "maree", external: 1)))
  end

  it "the searchbar searches other concerts on JamBase right away when submitted (Enter)" do
    get root_path

    expect(response.body).to include('name="external"')
  end

  it "GET /search without a query lists upcoming concerts only (and announced ones without a date)" do
    upcoming = Event.create!(concert_hall: hall, date: Date.current + 3)
    undated = Event.create!(concert_hall: hall)
    past = Event.create!(concert_hall: hall, date: Date.current - 3)

    get search_path

    expect(response.body).to include("concerts à venir sur Live Memories", event_path(upcoming), event_path(undated))
    expect(response.body).not_to include(event_path(past))
    expect(JambaseClient).not_to have_received(:search)
  end

  it "GET /search without a query says when there is no upcoming concert" do
    Event.destroy_all

    get search_path

    expect(response.body).to include("Explorer", "Pas encore de Live Memories à venir.")
  end

  it "GET /search has its own search field updating the list (no navbar searchbar, no JamBase while typing)" do
    get search_path(query: "nova")

    expect(response.body).to include('data-turbo-frame="search_results"', '<turbo-frame id="search_results"')
    expect(response.body).not_to include('name="external"')
  end

  it "the navbar links to the search page (Explorer)" do
    get root_path

    expect(response.body).to include("Explorer", %(href="#{search_path}"))
  end

  it "GET /search does not call JamBase without the button, but offers it" do
    get search_path(query: "nova")

    expect(JambaseClient).not_to have_received(:search)
    expect(response.body).to include("pour « nova »", html_path(search_path(query: "nova", external: 1)))
  end

  it "GET /search/suggestions returns nothing under 3 characters" do
    get search_suggestions_path(query: "no")
    expect(response.body).to include("Aucun résultat")
  end

  context "with concerts found on JamBase" do
    let(:jambase_concerts) do
      [
        { id: "jambase:111", name: "Orage Mécanique at Le Phare", url: "https://www.jambase.com/show/orage",
          date: Date.new(2027, 4, 2), start_time: "21:00", venue: { id: "jambase:1", name: "Le Phare", city: "Nantes" },
          artists: [{ id: "jambase:7", name: "Orage Mécanique", genre: "Rock", headliner: true }] },
        { id: "jambase:222", name: "Déjà importé", url: nil, date: Date.new(2027, 4, 3), start_time: nil,
          venue: { id: "jambase:2", name: "Le Hangar 42", city: "Paris" }, artists: [] }
      ]
    end

    before { event.update!(jambase_id: "jambase:222") }

    it "GET /search with the button (external=1) lists those that are not in the database yet, with an add button" do
      get search_path(query: "orage", external: 1)

      expect(response.body).to include("Autres concerts", "Orage Mécanique", "Le Phare, Nantes",
                                       "02/04/2027 à 21:00", "Concert data by JamBase", "https://www.jambase.com/show/orage")
      expect(response.body).to include(calendars_path(jambase_id: "jambase:111"))
      expect(response.body).not_to include("Déjà importé")
    end
  end

  context "when the visitor is not signed in" do
    before { sign_out :user }

    it "GET /search lists the matching events" do
      get search_path(query: "nova")
      expect(response).to have_http_status(:ok)
      expect(response.body).to include(event_path(event))
    end

    it "GET /search does not call JamBase" do
      get search_path(query: "nova")
      expect(JambaseClient).not_to have_received(:search)
    end

    it "GET /search/suggestions works too, without the button for other concerts" do
      get search_suggestions_path(query: "nova")
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Nova Kid")
      expect(response.body).not_to include("external=1")
    end

    it "the searchbar does not send external=1" do
      get root_path
      expect(response.body).not_to include('name="external"')
    end

    it "GET /search does not call JamBase, even with external=1" do
      get search_path(query: "nova", external: 1)
      expect(JambaseClient).not_to have_received(:search)
    end

    it "GET /events/:id asks to sign in" do
      get event_path(event)
      expect(response).to redirect_to(new_user_session_path)
      expect(flash[:alert]).to eq("Vous devez vous connecter ou créer un compte pour continuer.")
    end
  end
end
