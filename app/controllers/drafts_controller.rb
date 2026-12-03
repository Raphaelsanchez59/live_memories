# Brouillons : photos prises avec l'appareil photo de l'app, en attente de publication
class DraftsController < ApplicationController
  # GET /drafts : page "Mes brouillons"
  def index
    @drafts = policy_scope(Draft).includes(:event).with_attached_photo.order(created_at: :desc)
  end

  # POST /events/:event_id/drafts : appelé en JavaScript à chaque photo prise
  def create
    @draft = Draft.new(user: current_user, event: Event.find(params[:event_id]), photo: params[:photo])
    authorize @draft

    if @draft.save
      render json: { id: @draft.id }, status: :created
    else
      render json: { errors: @draft.errors.full_messages }, status: :unprocessable_entity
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
