class Media < ApplicationRecord
  belongs_to :user
  belongs_to :event
  has_one_attached :file
  has_many :reviews, as: :reviewable
  has_many :likes, as: :likeable
  validates :file, size: { less_than: 100.megabytes }, presence: :true
  after_create_commit :set_media_data

  private

  def set_media_data
    return unless file.attached?

    if file.content_type.start_with?('image/')
      update_column(:media_type, 'image')
    elsif file.content_type.start_with?('video/')
      file.open do |tempfile|
        test = Cloudinary::Uploader.upload(tempfile.path, resource_type: :video)
        update_columns(media_type: 'video', duration: test["duration"])
      end
    else
      update_column(:media_type, 'autre')
    end
  end

end
