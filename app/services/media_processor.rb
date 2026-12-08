# app/services/media_processor.rb
require "open3"
require "tempfile"

# Applique découpe + filtre à une vidéo AVANT son enregistrement
# (Active Storage / Cloudinary). Nécessite ffmpeg sur le serveur.
class MediaProcessor
  class Error < StandardError; end

  # Équivalents ffmpeg des filtres CSS de l'éditeur (rendu proche, pas identique)
  FILTERS = {
    "none"     => nil,
    "bw"       => "hue=s=0",
    "sepia"    => "colorchannelmixer=.393:.769:.189:0:.349:.686:.168:0:.272:.534:.131",
    "vintage"  => "curves=preset=vintage",
    "cool"     => "eq=saturation=1.1,colorbalance=rs=-.1:bs=.15",
    "warm"     => "eq=saturation=1.3,colorbalance=rs=.15:bs=-.15",
    "contrast" => "eq=contrast=1.4:saturation=1.2"
  }.freeze

  # Retourne un Tempfile (.mp4) prêt à être attaché. L'appelant doit faire `close!`.
  def self.edit_video(input_path, start: nil, finish: nil, filter: "none")
    start  = start.present?  ? Float(start)  : 0.0
    finish = finish.present? ? Float(finish) : nil
    raise Error, "Bornes de découpe invalides" if start.negative? || (finish && finish <= start)

    output = Tempfile.new(["edited", ".mp4"])
    output.close

    vf = [FILTERS[filter.to_s], "scale=-2:'min(720,ih)'"].compact.join(",")

    cmd = ["ffmpeg", "-y", "-loglevel", "error"]
    cmd += ["-ss", start.to_s] if start.positive?
    cmd += ["-i", input_path]
    cmd += ["-t", (finish - start).to_s] if finish
    cmd += ["-vf", vf,
            "-c:v", "libx264", "-preset", "veryfast", "-crf", "26", "-pix_fmt", "yuv420p",
            "-c:a", "aac", "-movflags", "+faststart", output.path]

    _out, err, status = Open3.capture3(*cmd) # tableau d'arguments : pas d'injection shell
    raise Error, err unless status.success?

    output.open # rouvre le fichier en lecture
    output
  rescue Errno::ENOENT
    raise Error, "ffmpeg n'est pas installé sur le serveur"
  end
end
