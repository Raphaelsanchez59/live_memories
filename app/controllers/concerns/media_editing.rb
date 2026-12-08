# app/controllers/concerns/media_editing.rb
# Logique commune Medias / Drafts : attache un fichier APRÈS retouche.
module MediaEditing
  extend ActiveSupport::Concern

  private

  def edit_params
    params.fetch(:edit, {}).permit(:filter, :trim_start, :trim_end)
  end

  # record : le modèle, name : le nom de la pièce jointe (:file, :photo...),
  # upload : le fichier envoyé par le formulaire (ou nil).
  #
  # - photo envoyée          -> déjà retouchée par le navigateur : attachée telle quelle
  # - vidéo envoyée          -> ffmpeg si retouches, puis attachée
  # - rien envoyé + source   -> fichier d'un brouillon : réutilisé tel quel (même blob, pas de
  #                             nouvel upload Cloudinary) ou retraité par ffmpeg si retouches
  # - rien envoyé (edit)     -> si vidéo existante + retouches : on retraite le fichier stocké
  def attach_edited_file(record, name, upload, source: nil)
    attachment = record.public_send(name)

    if upload.present?
      if video_content_type?(upload.content_type) && video_edits_requested?
        process_and_attach(record, name, upload.tempfile.path, upload.original_filename)
      else
        attachment.attach(upload)
      end
    elsif source&.attached?
      if video_content_type?(source.content_type) && video_edits_requested?
        original_name = source.filename.to_s
        source.blob.open do |tempfile|
          process_and_attach(record, name, tempfile.path, original_name)
        end
      else
        attachment.attach(source.blob)
      end
    elsif record.persisted? && attachment.attached? &&
          video_content_type?(attachment.content_type) && video_edits_requested?
      original_name = attachment.filename.to_s
      attachment.blob.open do |tempfile| # télécharge le fichier existant (Cloudinary)
        process_and_attach(record, name, tempfile.path, original_name)
      end
    end
    true
  rescue MediaProcessor::Error, ArgumentError => e
    Rails.logger.error("[MediaProcessor] #{e.message}")
    record.errors.add(name, "n'a pas pu être traité. Réessaie avec une autre vidéo.")
    false
  end

  def process_and_attach(record, name, path, original_name)
    @processed = MediaProcessor.edit_video(
      path,
      start: edit_params[:trim_start],
      finish: edit_params[:trim_end],
      filter: edit_params[:filter]
    )
    record.public_send(name).attach(
      io: @processed,
      filename: "#{File.basename(original_name, '.*')}.mp4",
      content_type: "video/mp4"
    )
  end

  def video_content_type?(content_type)
    content_type.to_s.start_with?("video/")
  end

  def video_edits_requested?
    (edit_params[:filter].present? && edit_params[:filter] != "none") ||
      edit_params[:trim_start].present? || edit_params[:trim_end].present?
  end
end
