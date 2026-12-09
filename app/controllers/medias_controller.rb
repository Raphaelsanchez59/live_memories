class MediasController < ApplicationController
  include MediaEditing

  before_action :set_event, only: [:new, :create, :edit, :update, :destroy]
  before_action :set_media, only: [:show, :edit, :update, :destroy]
  before_action :set_draft, only: [:new, :create] # publication d'un brouillon (?draft_id=...)

  def show
    @event = @media.event
    @review = Review.new
    authorize @media
  end

  def new
    @media = @event.medias.build
    authorize @media
  end

  def create
    # On construit le média SANS le fichier : il est attaché après édition
    @media = @event.medias.build(media_params.except(:file))
    @media.user = current_user
    @media.taken_at = @draft&.created_at || Time.current # heure de la prise (brouillon) ou de l'envoi
    authorize @media

    if attach_edited_file(@media, :file, media_params[:file], source: @draft&.photo) && @media.save
      @draft&.destroy # publié : le brouillon n'a plus lieu d'être
      redirect_to event_media_path(@event, @media)
    else
      render :new, status: :unprocessable_entity
    end
  ensure
    @processed&.close! # supprime le fichier temporaire ffmpeg
  end

  def edit
    authorize @media
  end

  def update
    authorize @media
    @media.assign_attributes(media_params.except(:file))

    if attach_edited_file(@media, :file, media_params[:file]) && @media.save
      redirect_to event_media_path(@event, @media)
    else
      render :edit, status: :unprocessable_entity
    end
  ensure
    @processed&.close!
  end

  def destroy
    authorize @media

    @media.destroy
    redirect_to event_path(@event), notice: "Media supprimée !", status: :see_other
  end

  private

  def set_event
    @event = Event.find(params[:event_id])
  end

  def set_media
    @media = Media.find(params[:id])
  end

  # Uniquement un brouillon de l'utilisateur connecté, et de ce concert
  def set_draft
    return if params[:draft_id].blank?

    @draft = policy_scope(Draft).where(event_id: @event.id).find_by(id: params[:draft_id])
    # Brouillon déjà publié (supprimé) : retour aux brouillons au lieu d'une erreur (#151)
    return if @draft

    skip_authorization
    redirect_to drafts_path(event_id: @event.id), notice: "Ce brouillon a déjà été publié."
  end

  def media_params
    params.require(:media).permit(:title, :name, :content, :media_type, :duration, :event_id, :file)
  end
end
