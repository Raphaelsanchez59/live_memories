class MessagePolicy < ApplicationPolicy
  # Tout le monde peut lire le chat d'un concert
  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.all
    end
  end

  # On peut écrire seulement si on a ce concert dans son calendrier
  def create?
    user.present? && Calendar.exists?(user: user, event: record.event)
  end
end
