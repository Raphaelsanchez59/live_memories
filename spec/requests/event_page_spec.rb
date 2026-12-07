require 'rails_helper'

# Event page: header like the artist and concert hall pages, and the "Souvenir" button
# only during the user's concert (same time slot as the REC button of the navbar)
RSpec.describe "Event page", type: :request do
  include Devise::Test::IntegrationHelpers
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user) }
  let(:hall) { ConcertHall.create!(name: "Le Hangar 42", address_city: "Paris") }
  let(:headliner) { Artist.create!(name: "Marée Basse") }
  let(:opener) { Artist.create!(name: "Les Ombres") }
  let(:event) { Event.create!(concert_hall: hall, date: Date.current, start_time: "20:30") }

  before do
    EventArtist.create!(event: event, artist: opener, headliner: false)
    EventArtist.create!(event: event, artist: headliner, headliner: true)
    sign_in user
  end

  def page_text
    CGI.unescapeHTML(response.body)
  end

  it "shows the concert header, its line-up (headliner first) and its hall" do
    get event_path(event)

    expect(page_text).to include("Marée Basse, Les Ombres", "Ce soir", "Le Hangar 42 · Paris · 20:30",
                                 "Line-up", "Tête d'affiche", "Itinéraire")
    expect(page_text.index("Marée Basse")).to be < page_text.index("Les Ombres")
  end

  describe "Souvenir button" do
    let(:new_media_link) { new_event_media_path(event) }

    it "is shown to a user going to the concert, from 1h before its start" do
      Calendar.create!(user: user, event: event)

      travel_to(Time.zone.parse("#{Date.current} 19:45")) { get event_path(event) }

      expect(response.body).to include(new_media_link)
    end

    it "is hidden before that" do
      Calendar.create!(user: user, event: event)

      travel_to(Time.zone.parse("#{Date.current} 18:00")) { get event_path(event) }

      expect(response.body).not_to include(new_media_link)
    end

    it "is hidden to a user not going to the concert" do
      travel_to(Time.zone.parse("#{Date.current} 21:00")) { get event_path(event) }

      expect(response.body).not_to include(new_media_link)
    end

    it "is hidden on another day, even at the concert's time" do
      Calendar.create!(user: user, event: event)

      travel_to(Time.zone.parse("#{Date.current - 1} 21:00")) { get event_path(event) }

      expect(response.body).not_to include(new_media_link)
    end
  end
end
