require 'rails_helper'

RSpec.describe Media, type: :model do
  describe "media_type" do
    let(:hall) { ConcertHall.create!(name: "Le Phare", address_zip: "44000") }
    let(:media) { Media.new(user: create(:user), event: Event.create!(concert_hall: hall, date: Date.current)) }

    it "is 'video' for a video, without sending it to Cloudinary a second time" do
      allow(Cloudinary::Uploader).to receive(:upload)
      # identify: false keeps the given content type (the fake bytes are not a real MP4)
      media.file.attach(io: StringIO.new("fake video"), filename: "live.mp4", content_type: "video/mp4", identify: false)
      media.save!

      expect(media.reload.media_type).to eq("video")
      expect(Cloudinary::Uploader).not_to have_received(:upload)
    end

    it "is 'image' for a photo" do
      media.file.attach(io: file_fixture("artist.png").open, filename: "photo.png", content_type: "image/png")
      media.save!

      expect(media.reload.media_type).to eq("image")
    end
  end
end
