class SearchController < ApplicationController
  def index
    skip_policy_scope
    @query = params[:query]
    @results = @query.present? ? search(@query) : []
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
end
