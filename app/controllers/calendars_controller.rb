class CalendarsController < ApplicationController
  def create
    event = find_or_import_event
    return redirect_back(fallback_location: search_path, alert: "Ce concert est introuvable.") if event.nil?

    calendar = current_user.calendars.new(event: event)
    authorize calendar

    if calendar.save
      flash[:notice] = "Concert ajouté à votre calendrier."
    else
      flash[:alert] = "Ce concert est déjà dans votre calendrier."
    end
    redirect_after_create(event)
  end

  private

  def find_or_import_event
    if params[:jambase_id].present?
      EventImporter.new(params[:jambase_id]).call
    else
      Event.find(params[:event_id])
    end
  end

  def redirect_after_create(event)
    if params[:jambase_id].present?
      redirect_to event_path(event)
    else
      redirect_back fallback_location: event_path(event)
    end
  end
end
