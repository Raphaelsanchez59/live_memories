class Media < ApplicationRecord
  belongs_to :user
  belongs_to :event
  has_one_attached :file
  has_many :reviews, as: :reviewable
  has_many :likes, as: :likeable, dependent: :destroy
  validates :file, size: { less_than: 100.megabytes }, presence: :true
  after_create_commit :set_media_data

  private

  def set_media_data
    return unless file.attached?

    if file.content_type.start_with?('image/')
      update_column(:media_type, 'image')
    elsif file.content_type.start_with?('video/')
      # No Cloudinary call here: the video is already uploaded by Active Storage. Sending it again only to read
      # its duration left an orphan copy on Cloudinary for each video (duration is not displayed anywhere)
      update_column(:media_type, 'video')
    else
      update_column(:media_type, 'autre')
    end
  end

end
