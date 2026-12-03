# Concerts of a page (artist, concert hall) split into upcoming and past ones,
# plus the ids of those already in the current user's calendar.
#
#   include ConcertLists
#   load_concerts(@artist.events.includes(:concert_hall))
#   # => @upcoming_events, @past_events, @my_event_ids for the views
module ConcertLists
  extend ActiveSupport::Concern

  private

  def load_concerts(events)
    events = events.order(:date).to_a
    # A concert without a date is announced but not scheduled yet: listed with the upcoming ones
    @upcoming_events, @past_events = events.partition { |event| event.date.nil? || event.date >= Date.current }
    @past_events.reverse! # most recent first
    # One query to mark the concerts already in the user's calendar
    @my_event_ids = current_user.calendars.where(event_id: events.map(&:id)).pluck(:event_id)
  end
end
