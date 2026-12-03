# Prevents duplicates when concerts are imported from JamBase:
# - name_key: normalized name ("L'Olympia" -> "olympia", see NameKeyable), unique per artist / per hall and zip code
# - jambase_id: id of the record on JamBase, to find it again on the next import
# - events.name: JamBase event name ("Orelsan at Le Dôme"), used by Event#title when there is no artist
# - one concert per hall and per day
class AddNameKeysAndJambaseIds < ActiveRecord::Migration[8.1]
  # Bare models: the migration must keep working even if the app models (validations, callbacks) change later
  class MigrationArtist < ActiveRecord::Base
    self.table_name = "artists"
  end

  class MigrationConcertHall < ActiveRecord::Base
    self.table_name = "concert_halls"
  end

  def change
    add_column :artists, :name_key, :string
    add_column :artists, :jambase_id, :string
    add_column :concert_halls, :name_key, :string
    add_column :concert_halls, :jambase_id, :string
    add_column :events, :jambase_id, :string
    add_column :events, :name, :string

    # Fill name_key for the rows already in the database, before adding the unique indexes
    reversible do |direction|
      direction.up { backfill_name_keys }
    end

    add_index :artists, :name_key, unique: true
    add_index :artists, :jambase_id, unique: true
    add_index :concert_halls, %i[name_key address_zip], unique: true
    add_index :concert_halls, :jambase_id, unique: true
    add_index :events, :jambase_id, unique: true
    add_index :events, %i[concert_hall_id date], unique: true
  end

  private

  def backfill_name_keys
    [MigrationArtist, MigrationConcertHall].each do |model|
      model.reset_column_information
      model.find_each { |record| record.update_columns(name_key: NameKeyable.key_for(record.name)) }
    end
  end
end
