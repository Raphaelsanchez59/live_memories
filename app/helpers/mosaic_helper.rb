# Mosaïque des souvenirs d'un concert (events/_media_tabs), en quinconce.
module MosaicHelper
  # 1 grand + 8 petits = des lignes pleines : 4 lignes en 3 colonnes (téléphone), 3 lignes en 4 colonnes (ordinateur)
  MOSAIC_GROUP_SIZE = 9

  # Ordre d'affichage : un grand souvenir par groupe de 9, alternativement à gauche puis à droite.
  # Seuls les plus aimés (au moins 1 like) passent en grand, le plus aimé dans le premier groupe.
  # Les petits gardent l'ordre reçu (les plus récents d'abord).
  # Renvoie des paires [media, côté], côté = :left, :right ou nil (petit).
  def mosaic_layout(medias)
    medias = medias.to_a
    # Nombre de likes de chaque souvenir, en une seule requête : { media_id => nombre }
    likes = Like.where(likeable_type: "Media", likeable_id: medias.map(&:id)).group(:likeable_id).count

    big_count = (medias.size / MOSAIC_GROUP_SIZE.to_f).ceil
    bigs = medias.select { |media| likes[media.id].to_i.positive? }
                 .max_by(big_count) { |media| likes[media.id] }
    smalls = medias - bigs

    layout = []
    bigs.each_with_index do |big, index|
      layout << [big, index.even? ? :left : :right]
      layout.concat(smalls.shift(MOSAIC_GROUP_SIZE - 1).map { |media| [media, nil] })
    end
    layout + smalls.map { |media| [media, nil] }
  end
end
