require 'rails_helper'

# JambaseClient.search is replaced by fake concerts: no API call
RSpec.describe JambaseSeedsExport do
  def concert(id, artist, city, date)
    { id: "jambase:#{id}", date: Date.parse(date), venue: { id: "jambase:v#{city}", name: "Salle", city: city },
      artists: [{ id: "jambase:a#{artist}", name: artist }] }
  end

  let(:lio_tour) do
    [concert(1, "Lio", "Lille", "2026-12-14"), concert(2, "Lio", "Paris", "2026-12-17"),
     concert(3, "Shaka Lion", "Paris", "2026-12-12"), concert(4, "Lio", "Nantes", "2027-02-13")]
  end
  let(:pomme_tour) { [concert(5, "Pomme", "Reims", "2027-01-14"), concert(6, "Pomme", "Brest", "2027-01-30")] }
  let(:export) { described_class.new }

  before do
    stub_const("#{described_class}::MUST_HAVE", [["Lio", "Paris", %w[2026-12-17]], ["Lio", "Lyon", %w[2026-12-20]]])
    stub_const("#{described_class}::ARTISTS", ["Pomme"])
    stub_const("#{described_class}::HALLS", [])
    allow(JambaseClient).to receive(:search) { |name, **| name == "Lio" ? lio_tour : pomme_tour.first(3) }
  end

  it "keeps the must-have concerts and the next ones of each artist, without the close names" do
    ids = export.call.map { |concert| concert[:id] }

    expect(ids).to include("jambase:2", "jambase:1", "jambase:5")
    expect(ids).not_to include("jambase:3") # Shaka Lion
  end

  it "lists the must-have concerts JamBase does not have" do
    export.call

    expect(export.missing).to eq(["Lio in Lyon 2026-12-20"])
  end

  it "moves the last concert of a few tours to the past, never a must-have one, without its JamBase id" do
    concerts = export.call

    expect(concerts.select { |concert| concert[:moved_to_past] }).to all(include(id: nil, date: be < Date.current))
    expect(concerts.find { |concert| concert[:id] == "jambase:2" }[:date]).to eq(Date.new(2026, 12, 17))
    expect(concerts.pluck(:id)).not_to include("jambase:4", "jambase:6") # moved: Lio (Nantes) and Pomme (Brest)
  end
end
