# The events' search documents now also contain their concert hall's city (Event#concert_hall_search_text),
# so that "Lyon" finds the concerts in Lyon: rebuild the existing ones
class AddCityToEventsSearch < ActiveRecord::Migration[8.1]
  def up
    PgSearch::Multisearch.rebuild(Event)
  end

  def down
    # Nothing to undo: the documents are rebuilt from the model at the next save
  end
end
