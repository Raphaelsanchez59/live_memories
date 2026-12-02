class CalendarsController < ApplicationController
  def create
    event = Event.find(params[:event_id])
    calendar = current_user.calendars.new(event: event)
    authorize calendar

    if calendar.save
      flash[:notice] = "Concert ajouté à votre calendrier."
    else
      flash[:alert] = "Ce concert est déjà dans votre calendrier."
    end
    redirect_back fallback_location: event_path(event)
  end
end
