class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable
  has_many :media, dependent: :destroy
  has_many :reviews, dependent: :destroy
  has_many :likes, dependent: :destroy
  has_many :calendars, dependent: :destroy
  has_many :events, through: :calendars
  has_many :articles, dependent: :destroy
  has_many :messages, dependent: :destroy
  has_many :drafts, dependent: :destroy
  has_one_attached :avatar

  # Thème de couleurs choisi sur son profil (users/_theme_picker), posé sur <body data-lm-theme="...">.
  # Les couleurs de chaque thème sont dans $lm-themes (app/assets/stylesheets/config/_colors.scss).
  # validate: true → une valeur inconnue donne une erreur de validation au lieu d'une exception.
  enum :theme, { classic: "classic", backstage: "backstage", violet_night: "violet_night" },
       default: :classic, validate: true

  # Messagerie privée : mes places dans les conversations, mes conversations, mes messages
  has_many :conversation_participants, dependent: :destroy
  has_many :conversations, through: :conversation_participants
  has_many :direct_messages, dependent: :destroy

  # Badge de notification : conversations (et demandes) avec des messages non lus
  def unread_conversations_count
    conversation_participants.includes(:conversation).count(&:unread?)
  end

  # Abonnements : les lignes "follows" où je suis le follower (ceux que je suis)
  has_many :active_follows, class_name: "Follow", foreign_key: :follower_id, dependent: :destroy, inverse_of: :follower
  has_many :following, through: :active_follows, source: :followed

  # Abonnés : les lignes "follows" où je suis le followed (ceux qui me suivent)
  has_many :passive_follows, class_name: "Follow", foreign_key: :followed_id, dependent: :destroy, inverse_of: :followed
  has_many :followers, through: :passive_follows, source: :follower

  # Est-ce que je suis cet utilisateur ?
  def following?(other_user)
    following.include?(other_user)
  end

  # Amis = on se suit mutuellement
  def friends_with?(other_user)
    following?(other_user) && other_user.following?(self)
  end

  # Adresse lisible : /users/36-raph (l'id reste devant, donc User.find(params[:id]) marche toujours)
  def to_param
    return unless persisted? # pas encore enregistré : pas d'adresse (comportement normal de Rails)
    [id, nickname.to_s.parameterize].compact_blank.join("-")
  end

  def liked?(record)
    likes.exists?(likeable: record)
  end

end
