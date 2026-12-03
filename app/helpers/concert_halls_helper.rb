module ConcertHallsHelper
  # Google Maps search for the hall: opens the Maps app on a phone, ready for directions
  def concert_hall_maps_url(concert_hall)
    query = [concert_hall.name, concert_hall.address].compact_blank.join(", ")
    "https://www.google.com/maps/search/?api=1&query=#{ERB::Util.url_encode(query)}"
  end
end
