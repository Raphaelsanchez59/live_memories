# Brouillons : photos en attente de publication.
# On en crée avec la caméra de l'app pendant un concert, ou avec le "+" (profil, page Mes brouillons).
class DraftsController < ApplicationController
  # GET /drafts : page "Mes brouillons"
  # GET /drafts?event_id=54 : seulement les brouillons de ce concert (lien depuis la page concert, onglet "Mes médias")
  def index
    @drafts = policy_scope(Draft).includes(:event).with_attached_photo.order(created_at: :desc)
    return if params[:event_id].blank?

    @event = Event.find_by(id: params[:event_id])
    @drafts = @drafts.where(event: @event)
  end

  # POST /events/:event_id/drafts : caméra (JSON) ou "+" sur la page brouillons filtrée (HTML)
  # POST /drafts : "+" avec le menu "Pour quel concert ?" (profil, page brouillons complète)
  def create
    event_id = params[:event_id] || params.dig(:draft, :event_id)
    photo = params[:photo] || params.dig(:draft, :photo)
    @draft = Draft.new(user: current_user, event: Event.find_by(id: event_id), photo: photo)
    authorize @draft

    respond_to do |format|
      if @draft.save
        format.json { render json: { id: @draft.id }, status: :created }
        format.html { redirect_back fallback_location: drafts_path, notice: "Photo importée dans tes brouillons" }
      else
        format.json { render json: { errors: @draft.errors.full_messages }, status: :unprocessable_entity }
        format.html { redirect_back fallback_location: drafts_path, alert: "Import impossible : choisis une photo et un concert" }
      end
    end
  end

  # DELETE /drafts/:id : depuis la caméra (JavaScript) ou depuis la page brouillons
  def destroy
    @draft = Draft.find(params[:id])
    authorize @draft
    @draft.destroy

    respond_to do |format|
      format.json { head :no_content }
      format.html { redirect_back fallback_location: drafts_path, notice: "Brouillon supprimé", status: :see_other }
    end
  end
end
