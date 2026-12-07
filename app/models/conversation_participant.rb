# Une personne dans une conversation
# pending : demande de message / invitation pas encore acceptée · accepted : participe normalement
class ConversationParticipant < ApplicationRecord
  STATUSES = %w[pending accepted].freeze

  belongs_to :conversation
  belongs_to :user

  validates :status, inclusion: { in: STATUSES }
  validates :user_id, uniqueness: { scope: :conversation_id }

  def accepted?
    status == "accepted"
  end

  def pending?
    status == "pending"
  end

  # Y a-t-il un message des autres que je n'ai pas encore lu ?
  def unread?
    messages = conversation.direct_messages.where.not(user_id: user_id)
    messages = messages.where("direct_messages.created_at > ?", last_read_at) if last_read_at
    messages.exists?
  end

  # J'ouvre la conversation : tout est lu
  def mark_read!
    update_column(:last_read_at, Time.current)
  end
end
