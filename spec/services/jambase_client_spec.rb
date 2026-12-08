require 'rails_helper'

# The real API is never called: Net::HTTP.start gives a fake connection
RSpec.describe JambaseClient do
  let(:event_json) { JSON.parse(file_fixture("jambase/event.json").read) }
  let(:http) { instance_double(Net::HTTP) }
  let(:sent_requests) { [] } # the requests sent to the API

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with("JAMBASE_API_KEY", nil).and_return("jbd_test_key")
  end

  def response(body, response_class: Net::HTTPOK, code: "200")
    response = response_class.new("1.1", code, "")
    allow(response).to receive(:body).and_return(body.to_json)
    response
  end

  # Each API call returns the next response, and is recorded in sent_requests
  def stub_http(*responses)
    allow(http).to receive(:request) do |request|
      sent_requests << request
      responses.shift
    end
    allow(Net::HTTP).to receive(:start).and_yield(http)
  end

  describe ".search" do
    # Every search first looks for a city with this name: most examples find none
    let(:no_city) { response({ "cities" => [] }) }

    it "returns the concerts as simple hashes" do
      stub_http(no_city, response({ "events" => [event_json] }))

      concert = described_class.search("marée basse").first

      expect(concert).to include(id: "jambase:16000001", date: Date.new(2027, 3, 4), start_time: "20:30",
                                 url: "https://www.jambase.com/show/maree-basse-la-cigale-20270304")
      expect(concert[:venue]).to include(id: "jambase:9500001", name: "La Cigale", zip: "75018", city: "Paris")
    end

    it "lists the artists top of the bill first, with their headliner flag and genre" do
      stub_http(no_city, response({ "events" => [event_json] }))

      artists = described_class.search("marée basse").first[:artists]

      expect(artists).to eq([
                              { id: "jambase:50001", name: "Marée Basse", genre: "Hip hop rap", headliner: true,
                                image: "https://www.jambase.com/wp-content/uploads/2027/01/maree-basse-1480x832.jpg" },
                              { id: "jambase:50002", name: "Les Ombres", genre: "Indie", headliner: false, image: nil }
                            ])
    end

    it "ignores the placeholder JamBase gives to artists without a photo" do
      event_json["performer"].each do |performer|
        performer["image"] = "https://www.jambase.com/wp-content/uploads/2021/08/jambase-default-band-image-bw-1480x832.png"
      end
      stub_http(no_city, response({ "events" => [event_json] }))

      artists = described_class.search("marée basse").first[:artists]

      expect(artists.pluck(:image)).to eq([nil, nil])
    end

    it "searches upcoming concerts in France by artist name, with the key in the headers" do
      stub_http(no_city, response({ "events" => [event_json] }))

      described_class.search("marée basse")

      request = sent_requests.last
      expect(CGI.unescape(request.path)).to include("/v3/events?", "artistName=marée basse", "geoCountryIso2=FR",
                                                    "eventType=concerts")
      expect(request["Authorization"]).to eq("Bearer jbd_test_key")
      expect(request["User-Agent"]).to be_present
    end

    it "searches by venue name when no artist matches" do
      stub_http(no_city, response({ "events" => [] }), response({ "events" => [event_json] }))

      expect(described_class.search("cigale").size).to eq(1)
      expect(CGI.unescape(sent_requests.last.path)).to include("venueName=cigale")
    end

    it "searches the concerts of a city by its JamBase id when the keyword is a city name" do
      cities = [{ "identifier" => "jambase:1383981", "name" => "Lillebonne", "x-numUpcomingEvents" => 2 },
                { "identifier" => "jambase:1352601", "name" => "Lille", "x-numUpcomingEvents" => 186 }]
      stub_http(response({ "cities" => cities }), response({ "events" => [event_json] }))

      expect(described_class.search("lille").size).to eq(1)
      expect(CGI.unescape(sent_requests.first.path)).to include("/v3/geographies/cities?", "geoCityName=lille",
                                                                "geoCountryIso2=FR")
      expect(sent_requests.size).to eq(2)
      expect(CGI.unescape(sent_requests.last.path)).to include("/v3/events?", "geoCityId=jambase:1352601")
    end

    it "finds the city whatever the accents, case and dashes" do
      cities = [{ "identifier" => "jambase:1", "name" => "Saint-Étienne", "x-numUpcomingEvents" => 12 }]
      stub_http(response({ "cities" => cities }), response({ "events" => [event_json] }))

      described_class.search("saint etienne")

      expect(CGI.unescape(sent_requests.last.path)).to include("geoCityId=jambase:1")
    end

    it "searches by artist when no city has exactly this name" do
      cities = [{ "identifier" => "jambase:1383981", "name" => "Lillebonne", "x-numUpcomingEvents" => 2 }]
      stub_http(response({ "cities" => cities }), response({ "events" => [event_json] }))

      described_class.search("lille")

      expect(CGI.unescape(sent_requests.last.path)).to include("artistName=lille")
    end

    it "searches by artist when the city has no upcoming concert" do
      cities = [{ "identifier" => "jambase:1352601", "name" => "Lille", "x-numUpcomingEvents" => 0 }]
      stub_http(response({ "cities" => cities }), response({ "events" => [event_json] }))

      described_class.search("lille")

      expect(CGI.unescape(sent_requests.last.path)).to include("artistName=lille")
    end

    it "returns [] when the API is too slow" do
      allow(Net::HTTP).to receive(:start).and_raise(Net::OpenTimeout)

      expect(described_class.search("marée basse")).to eq([])
    end

    it "returns [] when the API refuses the key" do
      stub_http(response({}, response_class: Net::HTTPUnauthorized, code: "401"))

      expect(described_class.search("marée basse")).to eq([])
    end

    it "does not call the API without a key" do
      allow(ENV).to receive(:fetch).with("JAMBASE_API_KEY", nil).and_return(nil)
      allow(Net::HTTP).to receive(:start)

      expect(described_class.search("marée basse")).to eq([])
      expect(Net::HTTP).not_to have_received(:start)
    end
  end

  describe ".find" do
    it "returns one concert by its JamBase id" do
      stub_http(response({ "success" => true, "event" => event_json }))

      expect(described_class.find("jambase:16000001")).to include(id: "jambase:16000001")
      expect(sent_requests.first.path).to eq("/v3/events/id/jambase:16000001")
    end

    it "returns nil for an unknown id" do
      stub_http(response({ "success" => false }, response_class: Net::HTTPBadRequest, code: "400"))

      expect(described_class.find("jambase:1")).to be_nil
    end

    it "returns nil for a concert removed from JamBase" do
      stub_http(response({ "success" => true, "event" => { "identifier" => "jambase:1", "deletionStatus" => "deleted" } }))

      expect(described_class.find("jambase:1")).to be_nil
    end

    it "returns nil without calling the API for an invalid id" do
      allow(Net::HTTP).to receive(:start)

      expect(described_class.find("../quota")).to be_nil
      expect(Net::HTTP).not_to have_received(:start)
    end
  end
end
