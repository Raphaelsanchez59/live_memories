class EventArtist < ApplicationRecord
  belongs_to :event
  belongs_to :artist

  after_save :refresh_event_search_document
  after_destroy :refresh_event_search_document

  private

  def refresh_event_search_document
    event.update_pg_search_document
  end
end
