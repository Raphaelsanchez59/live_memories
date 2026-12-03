# Turns a JamBase concert into our records, without duplicates:
# finds or creates its concert hall, its artists, the event and the event_artists.
#
#   EventImporter.new("jambase:16418832").call # => the Event, or nil if JamBase does not know this concert
#
# A concert already fetched (hash from JambaseClient, e.g. saved for the seeds) is imported without any API call:
#
#   EventImporter.new(concert[:id], concert: concert).call
class EventImporter
  def initialize(jambase_id, concert: nil)
    @jambase_id = jambase_id
    @concert = concert
  end

  def call
    concert = @concert || JambaseClient.find(@jambase_id)
    return nil if concert.nil? || concert[:date].nil? || concert.dig(:venue, :name).blank?

    # All or nothing: no hall left alone if an artist fails
    ActiveRecord::Base.transaction do
      hall = find_or_create_hall(concert[:venue])
      event = find_or_create_event(concert, hall)
      add_artists(event, concert[:artists])
      event
    end
  end

  private

  # 1. Same JamBase id, 2. same name (written differently) in the same zip code, 3. new hall
  def find_or_create_hall(venue)
    hall = find_by_jambase_id(ConcertHall, venue[:id]) ||
           ConcertHall.same_name_as(venue[:name]).find_by(address_zip: venue[:zip])
    return remember_jambase_id(hall, venue[:id]) if hall

    ConcertHall.create!(jambase_id: venue[:id], name: venue[:name], address_street: venue[:street],
                        address_zip: venue[:zip], address_city: venue[:city], address_country: venue[:country])
  end

  # 1. Same JamBase id, 2. same hall on the same day, 3. new event
  def find_or_create_event(concert, hall)
    event = find_by_jambase_id(Event, concert[:id]) || Event.find_by(concert_hall: hall, date: concert[:date])
    return remember_jambase_id(event, concert[:id]) if event

    Event.create!(jambase_id: concert[:id], name: concert[:name], concert_hall: hall, date: concert[:date],
                  start_time: concert[:start_time])
  end

  # Headliner given by JamBase (else the first artist), unless the event already had artists
  def add_artists(event, artists)
    new_lineup = event.event_artists.none?
    headliner_given = artists.any? { |data| data[:headliner] }
    artists.each_with_index do |data, index|
      next if data[:name].blank?

      artist = find_or_create_artist(data)
      event.event_artists.find_or_create_by!(artist: artist) do |event_artist|
        event_artist.headliner = new_lineup && (headliner_given ? data[:headliner] : index.zero?)
      end
    end
  end

  # 1. Same JamBase id, 2. same name written differently, 3. new artist
  def find_or_create_artist(data)
    artist = find_by_jambase_id(Artist, data[:id]) || Artist.same_name_as(data[:name]).first
    artist = if artist
               remember_jambase_id(artist, data[:id])
             else
               Artist.create!(jambase_id: data[:id], name: data[:name], genre: data[:genre])
             end
    attach_photo_later(artist, data[:image])
    artist
  end

  # Downloaded in the background (the user does not wait for it). Rails runs the job once the import transaction
  # is committed, so the artist exists in the database when the job looks for it
  def attach_photo_later(artist, image_url)
    return if image_url.blank? || artist.photo.attached?

    AttachArtistPhotoJob.perform_later(artist.id, image_url)
  end

  # Without this guard, find_by(jambase_id: nil) would return any record created by hand
  def find_by_jambase_id(model, jambase_id)
    jambase_id.present? ? model.find_by(jambase_id: jambase_id) : nil
  end

  # A record we already had (e.g. from the seeds) gets its JamBase id: the next import finds it directly
  def remember_jambase_id(record, jambase_id)
    record.update!(jambase_id: jambase_id) if record.jambase_id.blank? && jambase_id.present?
    record
  end
end
