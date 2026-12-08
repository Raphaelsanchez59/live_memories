require "net/http"
require "json"

# Searches upcoming concerts in France with the JamBase Data API (v3) and turns them into simple hashes for the app.
# Docs: https://data.jambase.com/api/docs/getting-started
#
#   JambaseClient.search("Orelsan")        # => [{ id: "jambase:16418832", date: ..., venue: {...}, artists: [...] }]
#   JambaseClient.search("Lille")          # => the concerts in Lille
#   JambaseClient.search("Olympia")        # => the concerts at L’Olympia
#   JambaseClient.find("jambase:16418832") # => { id: "jambase:16418832", ... } or nil
#
# Free "Developer" plan: 1,000 calls a month, non-commercial use, "Concert data by JamBase" credit required
# (see the search page). A search first looks for a French city with exactly this name (1 call), then searches
# the concerts in this city (2 calls in all), or else by artist name, then by venue name when no artist matches
# (2 or 3 calls in all).
#
# It never raises: if the API is slow, down or the key is missing, search returns [] and find returns nil,
# so the search page keeps working with the local results only.
class JambaseClient
  BASE_URL = "https://api.data.jambase.com/v3"
  TIMEOUT = 5 # seconds
  ID_FORMAT = /\Ajambase:\d+\z/ # e.g. "jambase:16418832"
  DEFAULT_IMAGE = "jambase-default-band-image" # ".../jambase-default-band-image-bw-1480x832.png"

  def self.search(keyword, size: 10)
    return [] if keyword.blank?

    city_id = find_city_id(keyword)
    events = if city_id
               search_events(geoCityId: city_id, perPage: size)
             else
               search_events(artistName: keyword, perPage: size).presence ||
                 search_events(venueName: keyword, perPage: size)
             end
    events.map { |event| parse_event(event) }
  end

  def self.find(id)
    return nil unless id.to_s.match?(ID_FORMAT)

    event = get("/events/id/#{id}")&.dig("event")
    return nil if event.nil? || event["deletionStatus"].present? # removed from JamBase

    parse_event(event)
  end

  # Upcoming concerts in France (festivals excluded), soonest first
  def self.search_events(params)
    json = get("/events", params.merge(geoCountryIso2: "FR", eventType: "concerts", sort: "eventDate"))
    json&.dig("events") || []
  end

  # JamBase id of the French city named exactly like the keyword, with upcoming concerts
  # ("lille" -> "jambase:1352601"), or nil. Events can only be filtered by city id, not by city name.
  # The API returns every city starting with the keyword (Lille, Lillebonne...): keep the exact one only
  def self.find_city_id(keyword)
    cities = get("/geographies/cities", geoCityName: keyword, geoCountryIso2: "FR")&.dig("cities") || []
    city = cities.find do |candidate|
      NameKeyable.key_for(candidate["name"]) == NameKeyable.key_for(keyword) &&
        candidate["x-numUpcomingEvents"].to_i.positive?
    end
    city&.dig("identifier")
  end

  # --- HTTP ------------------------------------------------------------------

  # GET request on the API: the parsed JSON, or nil on any problem
  def self.get(path, params = {})
    api_key = ENV.fetch("JAMBASE_API_KEY", nil)
    return warn_and_return_nil("JAMBASE_API_KEY is missing") if api_key.blank?

    uri = URI("#{BASE_URL}#{path}")
    uri.query = URI.encode_www_form(params) if params.any?
    response = http_get(uri, api_key)
    return warn_and_return_nil("HTTP #{response.code} on #{path}") unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body)
  rescue StandardError => e # timeout, no network, invalid JSON...
    warn_and_return_nil("#{e.class}: #{e.message}")
  end

  def self.http_get(uri, api_key)
    request = Net::HTTP::Get.new(uri)
    request["Authorization"] = "Bearer #{api_key}"
    request["User-Agent"] = "LiveMemories/1.0" # required by JamBase
    request["Accept"] = "application/json"
    Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: TIMEOUT, read_timeout: TIMEOUT) do |http|
      http.request(request)
    end
  end

  def self.warn_and_return_nil(message)
    Rails.logger.warn("[JamBase] #{message}")
    nil
  end

  # --- JSON -> hashes with the same names as our models ------------------------

  def self.parse_event(event)
    {
      id: event["identifier"],
      name: event["name"],
      url: event["url"], # JamBase page of the concert: linked from the search results (attribution rules)
      date: parse_date(event["startDate"]),
      start_time: event["startDate"].to_s[11, 5].presence, # "2026-12-03T20:00:00" -> "20:00"
      venue: parse_venue(event["location"] || {}),
      artists: parse_artists(event["performer"] || [])
    }
  end

  # startDate is in the venue's local time, without offset ("2026-12-03T20:00:00"), or a date only
  def self.parse_date(value)
    Date.iso8601(value.to_s.first(10))
  rescue Date::Error
    nil
  end

  def self.parse_venue(location)
    address = location["address"] || {}
    {
      id: location["identifier"],
      # JamBase sometimes adds spaces ("75012 "): the zip code is compared to find duplicate halls
      name: location["name"].to_s.strip.presence,
      street: address["streetAddress"].to_s.strip.presence,
      zip: address["postalCode"].to_s.strip.presence,
      city: address["addressLocality"].to_s.strip.presence,
      country: address.dig("addressCountry", "name")
    }
  end

  # Top of the bill first (x-performanceRank 1); genre slug "hip-hop-rap" -> "Hip hop rap";
  # image: URL of a press photo on www.jambase.com
  def self.parse_artists(performers)
    performers.sort_by { |performer| performer["x-performanceRank"] || Float::INFINITY }.map do |performer|
      {
        id: performer["identifier"],
        name: performer["name"],
        genre: Array(performer["genre"]).first.to_s.tr("-", " ").capitalize.presence,
        headliner: performer["x-isHeadliner"] == true,
        image: parse_image(performer["image"])
      }
    end
  end

  # Without a photo, JamBase gives every artist the same black and white placeholder: not worth storing,
  # nor showing as their photo
  def self.parse_image(url)
    url.presence unless url.to_s.include?(DEFAULT_IMAGE)
  end

  private_class_method :search_events, :find_city_id, :get, :http_get, :warn_and_return_nil,
                       :parse_event, :parse_date, :parse_venue, :parse_artists, :parse_image
end
