# Messagerie privée : une conversation (à deux ou en groupe)
# Les personnes de la conversation sont dans conversation_participants
class CreateConversations < ActiveRecord::Migration[8.1]
  def change
    create_table :conversations do |t|
      t.string :title # facultatif : nom d'un groupe (vide pour une conversation à deux)

      t.timestamps
    end
  end
end
