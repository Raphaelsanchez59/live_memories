# Table utilisée par Solid Cable (chat en direct) en production.
# Elle était seulement dans db/cable_schema.rb, que "rails db:migrate" ne lit pas : sur Heroku elle n'existait pas.
class CreateSolidCableMessages < ActiveRecord::Migration[8.1]
  def up
    return if table_exists?(:solid_cable_messages) # déjà là : on ne touche à rien

    create_table :solid_cable_messages do |t|
      t.binary :channel, null: false
      t.binary :payload, null: false
      t.datetime :created_at, null: false
      t.bigint :channel_hash, null: false
      t.index :channel_hash
      t.index :created_at
    end
  end

  def down
    drop_table :solid_cable_messages, if_exists: true
  end
end
