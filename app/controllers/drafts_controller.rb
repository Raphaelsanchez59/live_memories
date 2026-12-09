# Brouillons : photos en attente de publication.
# On en crée avec la caméra de l'app pendant un concert, ou avec le "+" (profil, page Mes brouillons).
class DraftsController < ApplicationController
  include MediaEditing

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

  # GET /drafts/:id/edit : retoucher la photo (recadrage, filtre) avant publication
  def edit
    @draft = Draft.find_by(id: params[:id])
    # Brouillon déjà publié (supprimé) : retour aux brouillons au lieu d'une erreur (#151)
    unless @draft
      skip_authorization
      return redirect_to(drafts_path, notice: "Ce brouillon a déjà été publié.")
    end
    authorize @draft
  end

  # PATCH /drafts/:id : photo -> reçue déjà retouchée (JPEG) ; vidéo -> retraitée par ffmpeg.
  # Sans modification, aucun fichier n'est envoyé et rien ne change.
  def update
    @draft = Draft.find_by(id: params[:id])
    # Brouillon déjà publié (supprimé) : retour aux brouillons au lieu d'une erreur (#151)
    unless @draft
      skip_authorization
      return redirect_to(drafts_path, notice: "Ce brouillon a déjà été publié.")
    end
    authorize @draft

    if attach_edited_file(@draft, :photo, draft_params[:photo]) && @draft.save
      if params[:publish].present?
        # "Enregistrer et publier" : retouche enregistrée, on enchaîne sur le formulaire du média
        redirect_to new_event_media_path(@draft.event, draft_id: @draft.id)
      else
        redirect_to drafts_path(event_id: @draft.event_id), notice: "Brouillon retouché"
      end
    else
      render :edit, status: :unprocessable_entity
    end
  ensure
    @processed&.close! # supprime le fichier temporaire ffmpeg
  end

  # DELETE /drafts/:id : depuis la caméra (JavaScript) ou depuis la page brouillons
  def destroy
    @draft = Draft.find_by(id: params[:id])
    # Brouillon déjà publié (supprimé) : retour aux brouillons au lieu d'une erreur (#151)
    unless @draft
      skip_authorization
      return redirect_to(drafts_path, notice: "Ce brouillon a déjà été publié.")
    end
    authorize @draft
    @draft.destroy

    respond_to do |format|
      format.json { head :no_content }
      format.html do
        # Depuis l'éditeur, la page d'avant (l'éditeur de ce brouillon) n'existe plus : retour aux brouillons du concert
        if params[:from_editor]
          redirect_to drafts_path(event_id: @draft.event_id), notice: "Brouillon supprimé", status: :see_other
        else
          redirect_back fallback_location: drafts_path, notice: "Brouillon supprimé", status: :see_other
        end
      end
    end
  end

  private

  # fetch (et non require) : sans retouche, aucun paramètre :draft n'est envoyé
  def draft_params
    params.fetch(:draft, {}).permit(:photo)
  end
end
