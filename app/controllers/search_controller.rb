class SearchController < ApplicationController
  # Visitors can search and see the results list; opening a result (show page) still requires login
  skip_before_action :authenticate_user!, only: %i[index suggestions]

  def index
    skip_policy_scope
    @query = params[:query].to_s.strip
    # Without a query (navbar "Explorer"): every upcoming concert of Live Memories.
    # The page's search field updates this list while typing (Turbo Frame, see search/index)
    @results = @query.present? ? search(@query) : upcoming_concerts
    # JamBase only when asked (external=1): Enter in the searchbar or the "Chercher d'autres concerts" button.
    # The suggestions while typing search Live Memories only: each JamBase search costs API calls (1,000 a month)
    @external_search = user_signed_in? && @query.present? && params[:external].present?
    @external_results = @external_search ? external_search(@query) : []
  end

  def suggestions
    skip_authorization
    @query = params[:query]
    @results = @query.present? && @query.size > 2 ? search(@query, limit: 5) : []
    render layout: false
  end

  private

  def search(query, limit: nil)
    PgSearch.multisearch(query).includes(:searchable).limit(limit).map(&:searchable)
  end

  # Upcoming concerts (and announced ones without a date yet), the soonest first.
  # Hall and artists preloaded: the result rows show the hall name and event.title
  def upcoming_concerts
    Event.includes(:concert_hall, event_artists: :artist)
         .where(date: [Date.current.., nil])
         .order(:date)
  end

  def external_search(query)
    concerts = JambaseClient.search(query)
    known_ids = Event.where(jambase_id: concerts.pluck(:id)).pluck(:jambase_id)
    concerts.reject { |concert| known_ids.include?(concert[:id]) }
  end
end
