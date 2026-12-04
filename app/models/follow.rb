# Abonnement : follower suit followed (deux utilisateurs)
class Follow < ApplicationRecord
  belongs_to :follower, class_name: "User"
  belongs_to :followed, class_name: "User"

  # Une seule fois la même personne (doublé par l'index unique en base)
  validates :followed_id, uniqueness: { scope: :follower_id }
  # On ne peut pas se suivre soi-même
  validate :not_self

  private

  def not_self
    errors.add(:followed, "ne peut pas être toi-même") if follower_id == followed_id
  end
end
