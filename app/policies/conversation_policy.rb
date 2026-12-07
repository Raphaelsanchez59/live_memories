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

  # Page Détails : tous les participants
  def details?
    show?
  end

  # Renommer un groupe, y ajouter des membres : les membres qui ont accepté
  def update?
    record.group? && record.participant_for(user)&.accepted?
  end

  def add_members?
    update?
  end

  # Quitter un groupe : tout membre
  def leave?
    record.group? && record.participant?(user)
  end

  # Nommer / retirer un admin : seulement les admins d.un groupe
  def toggle_admin?
    record.group? && record.admin?(user)
  end

  # Supprimer : à deux, chacun des deux ; un groupe, seulement son créateur
  def destroy?
    record.group? ? record.admin?(user) : record.participant?(user)
  end

  # Accepter / refuser : seulement si j'ai une demande en attente dans cette conversation
  # Indicateur « en train d'écrire » : seulement si je peux écrire
  def typing?
    record.can_write?(user)
  end

  def accept?
    record.participant_for(user)&.pending?
  end

  def decline?
    accept?
  end
end
