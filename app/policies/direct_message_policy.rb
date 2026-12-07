class DirectMessagePolicy < ApplicationPolicy
  # Écrire : en son propre nom, et seulement si la conversation le permet
  # (acceptée, ou premier message d'une demande)
  def create?
    record.user == user && record.conversation.can_write?(user)
  end
end
