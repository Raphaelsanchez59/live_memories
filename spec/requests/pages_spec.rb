require 'rails_helper'

RSpec.describe "Pages", type: :request do
  include Devise::Test::IntegrationHelpers

  describe "GET / (home)" do
    context "when the visitor is not signed in" do
      it "shows the welcome text and the search bar, without the navbar" do
        get root_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("welcome__title", 'role="search"')
        expect(response.body).not_to include("navbar-lm")
      end
    end

    context "when the user is signed in" do
      let(:user) { create(:user) }

      before { sign_in user }

      it "shows the navbar, without the welcome text" do
        get root_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("navbar-lm")
        expect(response.body).not_to include("welcome__title")
      end

      it "invites the user to search when their calendar is empty" do
        get root_path

        expect(response.body).to include("Vous n'avez pas encore de concert dans votre calendrier.")
      end

      it "announces the concert of the day with its start time" do
        hall = ConcertHall.create!(name: "L'Écho", address_city: "Lyon")
        Calendar.create!(user: user, event: Event.create!(concert_hall: hall, date: Date.current, start_time: "20:30"))

        get root_path

        expect(response.body).to include("Ce soir · vous y allez", "Début 20:30")
      end

      context "with concerts in and out of the user's calendar" do
        let(:hall) { ConcertHall.create!(name: "Le Hangar 42", address_city: "Paris") }
        let(:my_event) { Event.create!(concert_hall: hall, date: Date.new(2030, 5, 10)) }
        let(:other_event) { Event.create!(concert_hall: hall, date: Date.new(2030, 5, 20)) } # not in the calendar

        before do
          Calendar.create!(user: user, event: my_event)
          other_event
        end

        it "lists only the user's concerts" do
          get root_path

          expect(response.body).to include(%(class="next-live__link stretched-link" href="#{event_path(my_event)}"))
          expect(response.body).not_to include(event_path(other_event))
        end

        it "highlights the days of the user's concerts for the requested month" do
          get root_path(month: "2030-05")

          expect(response.body).to include('Mai <span class="mini-calendar__year">2030</span>')
          expect(response.body).to include("mini-calendar__day--concert")
          expect(response.body).to include('aria-label="10 mai : Le Hangar 42"')
          # A concert the user did not add to their calendar is not highlighted
          expect(response.body).to include('<span class="mini-calendar__day">20</span>')
        end

        it "lists the most followed upcoming concerts with their number of users" do
          Calendar.create!(user: create(:user), event: my_event)

          get root_path

          expect(response.body).to include("Le top Live Memories", "10 mai · Le Hangar 42, Paris · 2 inscrits")
          expect(CGI.unescapeHTML(response.body)).to include("✓ J'y vais")
        end

        it "falls back to the current month when the month param is invalid" do
          get root_path(month: "n'importe quoi")

          expect(response).to have_http_status(:ok)
          month_title = %(#{I18n.l(Date.current, format: '%B').capitalize} <span class="mini-calendar__year">)
          expect(response.body).to include("#{month_title}#{Date.current.year}</span>")
        end
      end
    end
  end
end
