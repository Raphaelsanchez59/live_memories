class CalendarsController < ApplicationController
  def create
    event = find_or_import_event
    return redirect_back(fallback_location: search_path, alert: "Ce concert est introuvable.") if event.nil?

    calendar = current_user.calendars.new(event: event)
    authorize calendar

    if calendar.save
      # "J'y étais" for a past concert (to add one's memories), "J'y vais" for an upcoming one
      flash[:notice] = "C'est noté, #{event.past? ? 'tu y étais' : 'tu y vas'} ! Le concert est dans ton calendrier."
    else
      flash[:alert] = "Ce concert est déjà dans ton calendrier."
    end
    redirect_after_create(event)
  end

  # DELETE /calendars/:id : ne plus aller à un concert (on garde ses messages et ses brouillons)
  # On reste sur la page d'où on a cliqué (accueil, Explorer, page du concert...), comme pour l'ajout
  def destroy
    calendar = current_user.calendars.find(params[:id])
    authorize calendar
    event = calendar.event
    calendar.destroy
    notice = event.past? ? "C'est noté, tu n'y étais pas." : "C'est noté, tu n'y vas plus."
    redirect_back fallback_location: event_path(event), notice: notice, status: :see_other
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
