# Messagerie privée : une conversation à deux ou en groupe
# Les personnes sont dans conversation_participants (chacune avec son statut et sa dernière lecture)
class Conversation < ApplicationRecord
  has_many :conversation_participants, dependent: :destroy
  has_many :users, through: :conversation_participants
  has_many :direct_messages, dependent: :destroy

  # Toutes les conversations dont un utilisateur fait partie
  scope :involving, ->(user) { where(id: ConversationParticipant.where(user: user).select(:conversation_id)) }

  # La conversation à deux (sans titre de groupe) entre deux personnes, si elle existe
  def self.direct_between(user_a, user_b)
    involving(user_a).where(title: nil).includes(:conversation_participants).find do |conversation|
      conversation.conversation_participants.map(&:user_id).sort == [user_a.id, user_b.id].sort
    end
  end

  # Commencer une conversation à deux : moi accepté d'office, l'autre en "demande" sauf si on est Amis
  def self.start_direct!(creator, other)
    transaction do
      conversation = create!
      conversation.conversation_participants.create!(user: creator, status: "accepted", admin: true)
      conversation.conversation_participants.create!(user: other, status: creator.friends_with?(other) ? "accepted" : "pending")
      conversation
    end
  end

  # Creer un groupe : moi accepte, chaque membre invite (les Amis sont ajoutes directement, les autres en demande)
  def self.start_group!(creator, members, title: nil)
    transaction do
      conversation = create!(title: title.presence)
      conversation.conversation_participants.create!(user: creator, status: "accepted", admin: true)
      members.uniq.excluding(creator).each do |member|
        status = creator.friends_with?(member) ? "accepted" : "pending"
        conversation.conversation_participants.create!(user: member, status: status)
      end
      conversation
    end
  end

  # Groupe : un titre, ou plus de 2 personnes
  def group?
    title.present? || conversation_participants.count > 2
  end

  # Createur : le premier participant enregistre (start_direct! et start_group! le creent en premier)
  def creator
    conversation_participants.order(:id).first&.user
  end

  # Ajouter des membres a un groupe : les Amis de celui qui ajoute sont acceptes, les autres invites
  def add_members!(inviter, members)
    transaction do
      members.each do |member|
        next if participant?(member)

        status = inviter.friends_with?(member) ? "accepted" : "pending"
        conversation_participants.create!(user: member, status: status)
      end
    end
  end

  # Admin du groupe : peut nommer / retirer des admins et supprimer le groupe
  def admin?(user)
    participant_for(user)&.admin? || false
  end

  # Toujours au moins un admin : sinon le membre le plus ancien le devient (ex. : le dernier admin a quitte le groupe)
  def ensure_admin!
    return if conversation_participants.exists?(admin: true)

    conversation_participants.order(:id).first&.update!(admin: true)
  end

  def participant_for(user)
    conversation_participants.find_by(user: user)
  end

  def participant?(user)
    user.present? && conversation_participants.exists?(user: user)
  end

  # Les autres personnes de la conversation
  def other_users(user)
    users.where.not(id: user.id)
  end

  # Nom affiché : titre du groupe, sinon le(s) pseudo(s) des autres
  def display_name(user)
    title.presence || other_users(user).map(&:nickname).join(", ")
  end

  # Écrire : il faut avoir accepté. Si personne d'autre n'a encore accepté (demande en attente),
  # on n'a droit qu'au premier message
  def can_write?(user)
    return false unless participant_for(user)&.accepted?
    return true if conversation_participants.where.not(user: user).exists?(status: "accepted")

    !direct_messages.exists? # exists? interroge la base : ne compte pas le message en cours de création
  end

  def last_message
    direct_messages.order(:created_at).last
  end
end
