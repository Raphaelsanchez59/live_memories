class PagesController < ApplicationController
  skip_before_action :authenticate_user!, only: [:home]

  def home
    @spotlight_event, @other_events = Event.spotlight_and_others
  end
end
