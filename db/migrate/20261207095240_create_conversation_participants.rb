# Une personne dans une conversation
# status : "pending" (demande / invitation pas encore acceptée) ou "accepted"
# last_read_at : sa dernière lecture, pour compter ses messages non lus
class CreateConversationParticipants < ActiveRecord::Migration[8.1]
  def change
    create_table :conversation_participants do |t|
      t.references :conversation, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :status, null: false, default: "pending"
      t.datetime :last_read_at

      t.timestamps
    end

    # Une personne n'est qu'une fois dans la même conversation
    add_index :conversation_participants, [:conversation_id, :user_id], unique: true
  end
end
