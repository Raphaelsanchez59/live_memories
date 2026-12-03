require 'rails_helper'

# No network: URI#open is replaced by the small PNG of spec/fixtures/files
RSpec.describe AttachArtistPhotoJob do
  let(:artist) { Artist.create!(name: "Marée Basse") }
  let(:photo_url) { "https://www.jambase.com/wp-content/uploads/2027/01/maree-basse-1480x832.jpg" }

  def downloaded_file(content_type: "image/png")
    file = StringIO.new(file_fixture("artist.png").binread)
    file.define_singleton_method(:content_type) { content_type }
    file
  end

  it "attaches the downloaded JamBase photo to the artist" do
    allow_any_instance_of(URI::HTTPS).to receive(:open).and_return(downloaded_file) # rubocop:disable RSpec/AnyInstance

    described_class.perform_now(artist.id, photo_url)

    expect(artist.reload.photo).to be_attached
    expect(artist.photo.filename.to_s).to eq("maree-basse-1480x832.jpg")
  end

  it "never downloads an image from another website" do
    allow_any_instance_of(URI::HTTPS).to receive(:open) # rubocop:disable RSpec/AnyInstance

    described_class.perform_now(artist.id, "https://example.com/photo.jpg")
    described_class.perform_now(artist.id, "http://www.jambase.com/photo.jpg") # not HTTPS

    expect(artist.reload.photo).not_to be_attached
  end

  it "ignores a file that is not an image" do
    allow_any_instance_of(URI::HTTPS).to receive(:open).and_return(downloaded_file(content_type: "text/html")) # rubocop:disable RSpec/AnyInstance

    described_class.perform_now(artist.id, photo_url)

    expect(artist.reload.photo).not_to be_attached
  end

  it "does nothing when the artist was deleted" do
    expect { described_class.perform_now(0, photo_url) }.not_to raise_error
  end
end
