require "open-uri"

# Downloads an artist's press photo from JamBase and attaches it with Active Storage
# (Cloudinary in development and production, local disk in test). Enqueued by EventImporter.
class AttachArtistPhotoJob < ApplicationJob
  queue_as :default

  IMAGE_HOST = "www.jambase.com" # only download JamBase images, never any URL
  MAX_SIZE = 10.megabytes

  def perform(artist_id, image_url)
    artist = Artist.find_by(id: artist_id)
    return if artist.nil? || artist.photo.attached?

    uri = URI.parse(image_url.to_s)
    return unless uri.is_a?(URI::HTTPS) && uri.host == IMAGE_HOST

    file = uri.open(open_timeout: 5, read_timeout: 10)
    return unless file.content_type.start_with?("image/") && file.size <= MAX_SIZE

    artist.photo.attach(io: file, filename: File.basename(uri.path), content_type: file.content_type)
  end
end
