# Un message privé dans une conversation : du texte, une photo / vidéo, ou les deux
# Le média est attaché directement au message (aucun lien avec les brouillons ou les souvenirs)
# Diffusé en direct à tous ceux qui ont la conversation ouverte (comme le chat de la tribu)
class DirectMessage < ApplicationRecord
  MAX_IMAGE_SIZE = 10.megabytes
  MAX_VIDEO_SIZE = 50.megabytes # au-delà, l'envoi risque de dépasser les 30 s accordées par Heroku

  belongs_to :conversation, touch: true # touch : la conversation remonte en haut de la boîte de réception
  belongs_to :user

  has_one_attached :file # photo ou vidéo envoyée dans la conversation (Cloudinary, comme les souvenirs)

  validate :content_or_file
  validate :file_type_and_size

  after_create_commit :broadcast_to_conversation

  def video?
    file.attached? && file.content_type.to_s.start_with?("video/")
  end

  def image?
    file.attached? && file.content_type.to_s.start_with?("image/")
  end

  private

  # Un message vide (ni texte ni média) ne sert à rien
  def content_or_file
    errors.add(:content, "ne peut pas être vide") if content.blank? && !file.attached?
  end

  # Seulement des photos (10 Mo max) et des vidéos (50 Mo max)
  def file_type_and_size
    return unless file.attached?

    if image?
      errors.add(:file, "trop lourde : 10 Mo maximum pour une photo") if file.byte_size > MAX_IMAGE_SIZE
    elsif video?
      errors.add(:file, "trop lourde : 50 Mo maximum pour une vidéo") if file.byte_size > MAX_VIDEO_SIZE
    else
      errors.add(:file, "doit être une photo ou une vidéo")
    end
  end

  def broadcast_to_conversation
    # _later : diffusé en tâche de fond, après l'envoi du fichier vers Cloudinary (sinon image cassée)
    broadcast_append_later_to conversation, target: "direct_messages",
                                      partial: "direct_messages/direct_message", locals: { direct_message: self }
  end
end
