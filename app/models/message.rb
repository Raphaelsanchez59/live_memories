class Message < ApplicationRecord
  belongs_to :user
  belongs_to :event

  # Un message vide ne sert à rien
  validates :content, presence: { message: "Écris un message avant d'envoyer." }

  # Dès qu'un message est enregistré, on l'envoie à tous ceux qui ont le chat ouvert
  after_create_commit :broadcast_to_chat

  private

  def broadcast_to_chat
    broadcast_append_to event, target: "messages", partial: "messages/message", locals: { message: self }
  end
end
