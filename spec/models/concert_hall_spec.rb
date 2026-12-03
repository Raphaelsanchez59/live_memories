require 'rails_helper'

RSpec.describe ConcertHall, type: :model do
  it "refuses the same hall written differently in the same zip code" do
    ConcertHall.create!(name: "L'Olympia", address_zip: "75009")

    expect(ConcertHall.new(name: "Olympia", address_zip: "75009")).not_to be_valid
  end

  it "accepts the same name in another zip code" do
    ConcertHall.create!(name: "Le Zénith", address_zip: "75019")

    expect(ConcertHall.new(name: "Zénith", address_zip: "44800")).to be_valid
  end
end
