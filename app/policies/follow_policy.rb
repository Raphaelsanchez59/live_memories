class FollowPolicy < ApplicationPolicy
  # Listes : seulement les abonnements qui me concernent (ceux que je suis + ceux qui me suivent)
  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.where(follower: user).or(scope.where(followed: user))
    end
  end

  # S'abonner : seulement en son propre nom, et pas à soi-même
  def create?
    record.follower == user && record.followed != user
  end

  # Se désabonner : seulement ses propres abonnements
  def destroy?
    record.follower == user
  end
end
