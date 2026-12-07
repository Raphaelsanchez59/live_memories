# Admins d'un groupe : peuvent nommer / retirer des admins et supprimer le groupe
class AddAdminToConversationParticipants < ActiveRecord::Migration[8.1]
  def up
    add_column :conversation_participants, :admin, :boolean, default: false, null: false

    # Conversations existantes : le premier participant (le créateur) devient admin
    execute <<~SQL
      UPDATE conversation_participants SET admin = TRUE
      WHERE id IN (SELECT MIN(id) FROM conversation_participants GROUP BY conversation_id)
    SQL
  end

  def down
    remove_column :conversation_participants, :admin
  end
end
