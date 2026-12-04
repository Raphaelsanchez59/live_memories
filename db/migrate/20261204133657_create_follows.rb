# Abonnements : une ligne = "follower suit followed" (deux utilisateurs)
class CreateFollows < ActiveRecord::Migration[8.1]
  def change
    create_table :follows do |t|
      # Les deux colonnes pointent vers la table users (pas vers des tables "followers" / "followeds")
      t.references :follower, null: false, foreign_key: { to_table: :users }
      t.references :followed, null: false, foreign_key: { to_table: :users }

      t.timestamps
    end

    # On ne peut suivre la même personne qu'une seule fois
    add_index :follows, [:follower_id, :followed_id], unique: true
  end
end
