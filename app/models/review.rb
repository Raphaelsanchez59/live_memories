class Review < ApplicationRecord
  belongs_to :user
  belongs_to :reviewable, polymorphic: true # un média (commentaire) ou un commentaire (réponse)
  has_many :reviews, as: :reviewable, dependent: :destroy # les réponses : supprimer le commentaire les supprime
  has_many :likes, as: :likeable, dependent: :destroy # supprimer le commentaire supprime ses likes

  # Note facultative, de 1 à 5
  validates :rating, inclusion: { in: 1..5, message: "doit être entre 1 et 5" }, allow_nil: true

  # Les commentaires d'un média ET leurs réponses
  # (une réponse est attachée à un commentaire, pas au média : @media.reviews ne la contient pas)
  scope :for_media, lambda { |media|
    where(reviewable: media)
      .or(where(reviewable_type: "Review", reviewable_id: Review.where(reviewable: media).select(:id)))
  }

  # Une réponse = un Review dont la cible est un autre Review
  def reply?
    reviewable_type == "Review"
  end

  # Le commentaire principal du fil (un seul niveau, comme Instagram) :
  # répondre à une réponse = répondre au commentaire principal
  def thread_root
    reply? ? reviewable : self
  end
end
