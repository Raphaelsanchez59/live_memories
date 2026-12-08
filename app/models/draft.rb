# Brouillon : une photo OU une vidéo prise pendant un concert, à retravailler avant de la publier
class Draft < ApplicationRecord
  MAX_SIZE = 100.megabytes

  belongs_to :user
  belongs_to :event

  # Le nom reste "photo" (il peut contenir une vidéo) pour ne rien casser côté caméra et vues
  has_one_attached :photo

  validates :photo, presence: true
  validate :photo_is_image_or_video

  def video?
    photo.attached? && photo.content_type.to_s.start_with?("video/")
  end

  def image?
    photo.attached? && photo.content_type.to_s.start_with?("image/")
  end

  private

  def photo_is_image_or_video
    return unless photo.attached?

    errors.add(:photo, "doit être une image ou une vidéo") unless image? || video?
    errors.add(:photo, "est trop lourde (100 Mo maximum)") if photo.blob.byte_size > MAX_SIZE
  end
end
