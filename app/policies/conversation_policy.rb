class ConversationPolicy < ApplicationPolicy
  # Boîte de réception : seulement mes conversations
  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.involving(user)
    end
  end

  # Bouton "Message" sur un profil : tout utilisateur connecté (les non-Amis passent par une demande)
  def create?
    user.present?
  end

  # Formulaire "Nouveau groupe"
  def new?
    create?
  end

  # Ouvrir une conversation : seulement ses participants
  def show?
    record.participant?(user)
  end

  # Médias partagés : mêmes droits que la conversation
  def media?
    show?
  end

  # Accepter / refuser : seulement si j'ai une demande en attente dans cette conversation
  def accept?
    record.participant_for(user)&.pending?
  end

  def decline?
    accept?
  end
end
