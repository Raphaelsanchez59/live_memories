require 'rails_helper'

# Going to a concert (= having it in one's calendar): the 3 states of events/_calendar_button,
# "J'y vais" before the concert, "J'y étais" after
RSpec.describe "Calendar button", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:hall) { ConcertHall.create!(name: "Le Hangar 42", address_city: "Paris") }
  let(:event) { Event.create!(concert_hall: hall, date: Date.current + 7) }
  let(:past_event) { Event.create!(concert_hall: hall, date: Date.current - 7) }

  before { sign_in user }

  # The labels contain apostrophes, escaped in the HTML ("J&#39;y vais !")
  def page_text
    CGI.unescapeHTML(response.body)
  end

  it "offers to go to a concert the user is not going to" do
    get event_path(event)

    expect(page_text).to include("Y aller !", calendars_path(event_id: event.id))
    expect(page_text).not_to include("J'y vais !")
  end

  it "shows one 'J'y vais !' button on the event page, that becomes 'Je n'y vais plus' to stop going" do
    calendar = Calendar.create!(user: user, event: event)

    get event_path(event)

    expect(page_text).to include("J'y vais !", "Je n'y vais plus", "Tu n'y vas plus ?", calendar_path(calendar))
    expect(page_text).not_to include("Y aller !")
  end

  it "shows only the 'J'y vais !' status in the search results (no way to stop going there)" do
    calendar = Calendar.create!(user: user, event: event)

    get search_path

    expect(page_text).to include("J'y vais !")
    expect(page_text).not_to include("Je n'y vais plus", calendar_path(calendar))
  end

  it "POST /calendars adds the concert to the calendar" do
    expect { post calendars_path(event_id: event.id) }.to change(user.calendars, :count).by(1)

    expect(flash[:notice]).to eq("C'est noté, tu y vas ! Le concert est dans ton calendrier.")
  end

  it "DELETE /calendars/:id removes the concert from the calendar" do
    calendar = Calendar.create!(user: user, event: event)

    expect { delete calendar_path(calendar) }.to change(user.calendars, :count).by(-1)

    expect(response).to redirect_to(event_path(event))
    expect(flash[:notice]).to eq("C'est noté, tu n'y vas plus.")
  end

  it "DELETE /calendars/:id keeps the user on the page they came from (home, Explorer...)" do
    calendar = Calendar.create!(user: user, event: event)
    explore_url = search_url(query: "hangar")

    delete calendar_path(calendar), headers: { "HTTP_REFERER" => explore_url }

    expect(response).to redirect_to(explore_url)
    expect(response).to have_http_status(:see_other)
  end

  context "with a past concert" do
    it "offers 'J'y étais' instead of 'Y aller !'" do
      get event_path(past_event)

      expect(page_text).to include("J'y étais", calendars_path(event_id: past_event.id))
      expect(page_text).not_to include("Y aller !")
    end

    it "shows 'J'y étais !', that becomes 'Je n'y étais pas'" do
      Calendar.create!(user: user, event: past_event)

      get event_path(past_event)

      expect(page_text).to include("J'y étais !", "Je n'y étais pas", "Tu n'y étais pas ?")
      expect(page_text).not_to include("J'y vais !", "Je n'y vais plus")
    end

    it "says 'tu y étais' when added, and 'tu n'y étais pas' when removed" do
      post calendars_path(event_id: past_event.id)
      expect(flash[:notice]).to eq("C'est noté, tu y étais ! Le concert est dans ton calendrier.")

      delete calendar_path(user.calendars.find_by(event: past_event))
      expect(flash[:notice]).to eq("C'est noté, tu n'y étais pas.")
    end
  end
end
