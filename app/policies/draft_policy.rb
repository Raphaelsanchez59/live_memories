class DraftPolicy < ApplicationPolicy
  # Chacun ne voit que ses propres brouillons
  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.where(user: user)
    end
  end

  # Prendre une photo : seulement si on est inscrit au concert
  def create?
    Calendar.exists?(user: user, event: record.event)
  end

  # Supprimer : seulement ses propres brouillons
  def destroy?
    record.user == user
  end

  def edit?
    update?
  end

  def update?
    record.user == user
  end
end
