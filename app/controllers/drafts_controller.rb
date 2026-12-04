# Brouillons : photos en attente de publication.
# Deux façons d'en créer : la caméra de l'app pendant un concert, ou l'import d'une photo du téléphone depuis le profil.
class DraftsController < ApplicationController
  # GET /drafts : page "Mes brouillons"
  def index
    @drafts = policy_scope(Draft).includes(:event).with_attached_photo.order(created_at: :desc)
  end

  # POST /events/:event_id/drafts : caméra (JavaScript, réponse JSON)
  # POST /drafts : import depuis le profil (formulaire, concert choisi dans le menu)
  def create
    event_id = params[:event_id] || params.dig(:draft, :event_id)
    photo = params[:photo] || params.dig(:draft, :photo)
    @draft = Draft.new(user: current_user, event: Event.find_by(id: event_id), photo: photo)
    authorize @draft

    respond_to do |format|
      if @draft.save
        format.json { render json: { id: @draft.id }, status: :created }
        format.html { redirect_to user_path(current_user, tab: "brouillons"), notice: "Photo importée dans tes brouillons" }
      else
        format.json { render json: { errors: @draft.errors.full_messages }, status: :unprocessable_entity }
        format.html { redirect_to user_path(current_user, tab: "brouillons"), alert: "Import impossible : choisis une photo et un concert" }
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
      format.html { redirect_to drafts_path, notice: "Brouillon supprimé", status: :see_other }
    end
  end
end
