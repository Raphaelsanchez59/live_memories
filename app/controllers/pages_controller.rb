class PagesController < ApplicationController
  skip_before_action :authenticate_user!, only: [:home]

  def home
    @query = params[:q].to_s.strip
    @upcoming_events = []

    return if @query.blank?

    pattern = "%#{@query}%"
    @upcoming_events = Event
                       .left_joins(:concert_hall, event_artists: :artist)
                       .where("events.date >= ?", Date.current)
                       .where(
                         "artists.name ILIKE :q OR concert_halls.name ILIKE :q OR concert_halls.address_city ILIKE :q",
                         q: pattern
                       )
                       .distinct
                       .order(date: :asc)
  end
end
