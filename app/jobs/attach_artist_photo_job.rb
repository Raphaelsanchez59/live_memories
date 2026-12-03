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
    # JamBase can lie (a JPEG named .png and sent as image/png): trust the bytes, not the URL or the header
    content_type = Marcel::MimeType.for(file)
    return unless content_type.start_with?("image/") && file.size <= MAX_SIZE

    artist.photo.attach(io: file, filename: filename_for(uri, content_type), content_type: content_type)
  end

  private

  # The extension must match the real format: Cloudinary stores the image in its real format, and Active Storage
  # downloads it back with the filename's extension to analyze it. With a wrong extension, Cloudinary converts the
  # image, the checksum no longer matches and the analysis fails (ActiveStorage::IntegrityError).
  def filename_for(uri, content_type)
    extension = Marcel::Magic.new(content_type).extensions.first
    "#{File.basename(uri.path, '.*')}.#{extension}"
  end
end
