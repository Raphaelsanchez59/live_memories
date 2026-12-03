class SearchController < ApplicationController
  # Visitors can search and see the results list; opening a result (show page) still requires login
  skip_before_action :authenticate_user!, only: %i[index suggestions]

  def index
    skip_policy_scope
    @query = params[:query]
    @results = @query.present? ? search(@query) : []
    @external_results = user_signed_in? && @query.present? ? external_search(@query) : []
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

  def external_search(query)
    concerts = JambaseClient.search(query)
    known_ids = Event.where(jambase_id: concerts.pluck(:id)).pluck(:jambase_id)
    concerts.reject { |concert| known_ids.include?(concert[:id]) }
  end
end
