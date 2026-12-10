require "rails_helper"

RSpec.describe "Common lives on another member's profile", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user, nickname: "Guillaume") }
  let(:member) { create(:user, nickname: "Louis") }

  def concert(hall_name, date, going: [])
    hall = ConcertHall.create!(name: hall_name, address_city: "Paris")
    Event.create!(concert_hall: hall, date: date).tap do |event|
      going.each { |someone| Calendar.create!(user: someone, event: event) }
    end
  end

  def tab_text(id)
    Nokogiri::HTML(response.body).at_css("##{id}").text
  end

  before { sign_in user }

  it "lists the shared concerts and the member's upcoming concerts the user is not going to" do
    concert("La Cigale", 1.month.from_now.to_date, going: [user, member])
    concert("Le Transbordeur", 2.months.from_now.to_date, going: [member])
    concert("L'Olympia", 1.month.ago.to_date, going: [member])
    concert("Le Zénith", 1.month.from_now.to_date, going: [user])

    get user_path(member)

    expect(response.body).to include("Lives partagés · 1", "Lives à partager · 1")
    expect(tab_text("lives-shared")).to include("La Cigale")
    expect(tab_text("lives-to-share")).to include("Le Transbordeur")
    expect(tab_text("lives-to-share")).not_to include("La Cigale", "L'Olympia", "Le Zénith")
  end

  it "shows a shared concert without a date" do
    concert("La Cigale", nil, going: [user, member])

    get user_path(member)

    expect(tab_text("lives-shared")).to include("La Cigale")
  end

  it "opens the lives to share tab when there is no shared concert" do
    concert("Le Transbordeur", 1.month.from_now.to_date, going: [member])

    get user_path(member)

    active_tab = Nokogiri::HTML(response.body).at_css(".lives-tabs .nav-link.active")
    expect(active_tab.text).to include("Lives à partager")
  end

  it "does not show the section on the user's own profile" do
    get user_path(user)

    expect(response.body).not_to include("Lives à partager")
  end
end
