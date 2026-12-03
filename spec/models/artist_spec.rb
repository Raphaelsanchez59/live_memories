require 'rails_helper'

RSpec.describe Artist, type: :model do
  it "stores a normalized name key" do
    expect(Artist.create!(name: "Céleste Ray").name_key).to eq("celeste ray")
  end

  it "refuses the same artist written differently" do
    Artist.create!(name: "Marée Basse")

    expect(Artist.new(name: "maree basse")).not_to be_valid
  end

  it "is found by a name written differently" do
    artist = Artist.create!(name: "Les Ombres")

    expect(Artist.same_name_as("OMBRES")).to contain_exactly(artist)
  end

  it "refuses two artists with the same JamBase id" do
    Artist.create!(name: "Nova Kid", jambase_id: "jambase:52926")

    expect(Artist.new(name: "Autre", jambase_id: "jambase:52926")).not_to be_valid
  end
end
