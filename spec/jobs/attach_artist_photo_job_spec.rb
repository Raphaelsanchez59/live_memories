require 'rails_helper'

# No network: URI#open is replaced by the small PNG of spec/fixtures/files
RSpec.describe AttachArtistPhotoJob do
  let(:artist) { Artist.create!(name: "Marée Basse") }
  let(:photo_url) { "https://www.jambase.com/wp-content/uploads/2027/01/maree-basse-1480x832.jpg" }

  # content_type: the header sent by the server, which can be wrong
  def downloaded_file(content_type: "image/jpeg", body: file_fixture("artist.png").binread)
    file = StringIO.new(body)
    file.define_singleton_method(:content_type) { content_type }
    file
  end

  it "attaches the downloaded JamBase photo to the artist" do
    allow_any_instance_of(URI::HTTPS).to receive(:open).and_return(downloaded_file) # rubocop:disable RSpec/AnyInstance

    described_class.perform_now(artist.id, photo_url)

    expect(artist.reload.photo).to be_attached
  end

  # A PNG sent as maree-basse-1480x832.jpg (image/jpeg): Cloudinary would convert it back to JPEG when Active Storage
  # downloads it to analyze it, and the checksum would no longer match (ActiveStorage::IntegrityError)
  it "names the photo after its real format, not the URL or the header" do
    allow_any_instance_of(URI::HTTPS).to receive(:open).and_return(downloaded_file) # rubocop:disable RSpec/AnyInstance

    described_class.perform_now(artist.id, photo_url)

    expect(artist.reload.photo.filename.to_s).to eq("maree-basse-1480x832.png")
    expect(artist.photo.content_type).to eq("image/png")
  end

  it "never downloads an image from another website" do
    allow_any_instance_of(URI::HTTPS).to receive(:open) # rubocop:disable RSpec/AnyInstance

    described_class.perform_now(artist.id, "https://example.com/photo.jpg")
    described_class.perform_now(artist.id, "http://www.jambase.com/photo.jpg") # not HTTPS

    expect(artist.reload.photo).not_to be_attached
  end

  it "ignores a file that is not an image" do
    error_page = downloaded_file(content_type: "image/jpeg", body: "<!DOCTYPE html><html><body>404</body></html>")
    allow_any_instance_of(URI::HTTPS).to receive(:open).and_return(error_page) # rubocop:disable RSpec/AnyInstance

    described_class.perform_now(artist.id, photo_url)

    expect(artist.reload.photo).not_to be_attached
  end

  it "does nothing when the artist was deleted" do
    expect { described_class.perform_now(0, photo_url) }.not_to raise_error
  end
end
