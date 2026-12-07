class UserPolicy < ApplicationPolicy
  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.all
    end
  end

  def show?
    true
  end

  def avatar?
    record == user
  end

  # Seul l'utilisateur lui-même peut signaler qu'il a installé l'app
  def app_installed?
    record == user
  end

  # Seul l'utilisateur lui-même choisit son thème de couleurs
  def theme?
    record == user
  end
end
