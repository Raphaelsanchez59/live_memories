class CalendarsController < ApplicationController
  def create
    event = find_or_import_event
    return redirect_back(fallback_location: search_path, alert: "Ce concert est introuvable.") if event.nil?

    calendar = current_user.calendars.new(event: event)
    authorize calendar

    if calendar.save
      flash[:notice] = "Tu suis ce concert : il est dans ton calendrier."
    else
      flash[:alert] = "Tu suis déjà ce concert."
    end
    redirect_after_create(event)
  end

  # DELETE /calendars/:id : se désinscrire d'un concert (on garde ses messages et ses brouillons)
  def destroy
    calendar = current_user.calendars.find(params[:id])
    authorize calendar
    event = calendar.event
    calendar.destroy
    redirect_to event_path(event), notice: "Tu ne suis plus ce concert.", status: :see_other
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
