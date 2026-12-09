require 'rails_helper'

RSpec.describe "Artist page", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:artist) { Artist.create!(name: "Marée Basse", genre: "Rock") }
  let(:cigale) { ConcertHall.create!(name: "La Cigale", address_city: "Paris") }
  let(:transbordeur) { ConcertHall.create!(name: "Le Transbordeur", address_city: "Lyon") }

  def concert(hall, date)
    Event.create!(concert_hall: hall, date: date).tap { |event| event.artists << artist }
  end

  before { sign_in user }

  it "splits the upcoming and the past concerts" do
    concert(cigale, 1.month.from_now.to_date)
    concert(transbordeur, 1.month.ago.to_date)

    get artist_path(artist)

    upcoming, past = response.body.split("Concerts passés")
    expect(upcoming).to include("Prochains concerts", "La Cigale")
    expect(upcoming).not_to include("Le Transbordeur")
    expect(past).to include("Le Transbordeur")
  end

  it "says when there is no upcoming concert, and hides the past section without past concerts" do
    get artist_path(artist)

    expect(response.body).to include("Aucun concert à venir")
    expect(response.body).not_to include("Concerts passés")
  end

  it "marks the concerts already in the user's calendar" do
    event = concert(cigale, 1.month.from_now.to_date)
    Calendar.create!(user: user, event: event)

    get artist_path(artist)

    expect(CGI.unescapeHTML(response.body)).to include("J'y vais !")
  end

  it "says 'J'y étais !' on the past concerts of the user's calendar" do
    event = concert(cigale, 1.month.ago.to_date)
    Calendar.create!(user: user, event: event)

    get artist_path(artist)

    expect(CGI.unescapeHTML(response.body)).to include("J'y étais !")
    expect(CGI.unescapeHTML(response.body)).not_to include("J'y vais !")
  end

  it "shows the photo when the artist has one" do
    artist.photo.attach(io: file_fixture("artist.png").open, filename: "artist.png", content_type: "image/png")

    get artist_path(artist)

    expect(response.body).to include("event-poster__photo")
  end

  it "links to the search of more concerts for the artist" do
    get artist_path(artist)

    expect(response.body).to include(ERB::Util.html_escape(search_path(query: "Marée Basse", external: 1)))
  end
end
