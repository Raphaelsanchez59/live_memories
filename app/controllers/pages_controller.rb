class PagesController < ApplicationController
  skip_before_action :authenticate_user!, only: [:home]

  def home
    # Visitors only see the welcome text and the search bar: no need to load events for them
    return unless user_signed_in?

    @spotlight_event, @other_events = Event.spotlight_and_others
  end
end
