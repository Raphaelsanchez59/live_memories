class LikesController < ApplicationController
  before_action :set_media

  def create
    @like = current_user.likes.find_or_initialize_by(likeable: @media)
    authorize @like
    @like.save
    redirect_back fallback_location: event_media_path(@event, @media)
  end

  def destroy
    # find_by (sans !) : au 2e clic rapide, c'est déjà supprimé → on ne fait rien, sans erreur (#159)
    @like = current_user.likes.find_by(likeable: @media)
    if @like
      authorize @like
      @like.destroy
    else
      skip_authorization
    end
    redirect_back fallback_location: event_media_path(@event, @media)
  end

  private

  def set_media
    @event = Event.find(params[:event_id])
    @media = @event.medias.find(params[:media_id])
  end

end
