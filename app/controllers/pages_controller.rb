class PagesController < ApplicationController
  skip_before_action :authenticate_user!, only: [:home]

  def home
    # Visitors: welcome page with the most followed upcoming concerts (as tickets) and the number of upcoming concerts
    unless user_signed_in?
      @popular_events = Event.most_followed(4)
      @upcoming_count = Event.where(date: Date.current..).count
      return
    end

    # Only the concerts the user added to their calendar (a class method called on a relation
    # runs inside that relation: spotlight_and_others only sees current_user.events)
    @spotlight_event, @other_events = current_user.events.spotlight_and_others

    # Mini calendar: concerts the user added to their calendar, for the displayed month only
    @month = month_param
    @calendar_events = current_user.events
                                   .where(date: @month.all_month)
                                   .includes(:concert_hall)

    # Top 5 of the upcoming concerts with the most users on Live Memories,
    # plus the ones already in the user's calendar (one query)
    @popular_events = Event.most_followed
    @popular_saved_ids = current_user.calendars.where(event_id: @popular_events.map(&:id)).pluck(:event_id)
  end

  private

  # "2026-12" (sent by the calendar arrows) => 1 Dec 2026. Current month if missing or invalid.
  def month_param
    Date.strptime(params[:month].to_s, "%Y-%m")
  rescue Date::Error
    Date.current
  end
end
