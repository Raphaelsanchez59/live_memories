require 'rails_helper'

RSpec.describe "Concert hall page", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:hall) do
    ConcertHall.create!(name: "La Cigale", address_street: "120 Boulevard de Rochechouart",
                        address_zip: "75018", address_city: "Paris", phone_number: "01 49 25 89 99")
  end

  def concert(artist_name, date)
    Event.create!(concert_hall: hall, date: date).tap do |event|
      EventArtist.create!(event: event, artist: Artist.create!(name: artist_name, genre: "Rock"), headliner: true)
    end
  end

  before { sign_in user }

  it "splits the upcoming and the past concerts, with their artists" do
    concert("Marée Basse", 1.month.from_now.to_date)
    concert("Les Ombres", 1.month.ago.to_date)

    get concert_hall_path(hall)

    upcoming, past = response.body.split("Concerts passés")
    expect(upcoming).to include("Prochains concerts", "Marée Basse")
    expect(upcoming).not_to include("Les Ombres")
    expect(past).to include("Les Ombres")
  end

  it "marks the concerts already in the user's calendar" do
    Calendar.create!(user: user, event: concert("Marée Basse", 1.month.from_now.to_date))

    get concert_hall_path(hall)

    expect(CGI.unescapeHTML(response.body)).to include("J'y vais !")
  end

  it "shows the address, with directions and a phone link" do
    get concert_hall_path(hall)

    expect(response.body).to include("120 Boulevard de Rochechouart, 75018 Paris", "google.com/maps", "tel:0149258999")
  end

  it "has no phone link without a phone number" do
    hall.update!(phone_number: nil)

    get concert_hall_path(hall)

    expect(response.body).not_to include("tel:")
  end

  it "links to the search of more concerts in the hall" do
    get concert_hall_path(hall)

    expect(response.body).to include(ERB::Util.html_escape(search_path(query: "La Cigale", external: 1)))
  end
end
