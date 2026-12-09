# Like d'un commentaire (Review) sur un média
# Même principe que LikesController (like d'un média) : la table likes est polymorphe (likeable)
class ReviewLikesController < ApplicationController
  before_action :set_review

  # POST /events/:event_id/medias/:media_id/reviews/:review_id/like
  def create
    @like = current_user.likes.find_or_initialize_by(likeable: @review) # find_or_initialize : pas de double like
    authorize @like
    @like.save
    redirect_back fallback_location: event_media_path(@event, @media)
  end

  # DELETE /events/:event_id/medias/:media_id/reviews/:review_id/like
  def destroy
    # find_by (sans !) : au 2e clic rapide, c'est déjà supprimé → on ne fait rien, sans erreur (#159)
    @like = current_user.likes.find_by(likeable: @review) # current_user.likes : on ne retire que SON like
    if @like
      authorize @like
      @like.destroy
    else
      skip_authorization
    end
    redirect_back fallback_location: event_media_path(@event, @media)
  end

  private

  def set_review
    @event = Event.find(params[:event_id])
    @media = @event.medias.find(params[:media_id])
    @review = Review.for_media(@media).find(params[:review_id]) # commentaires ET réponses
  end
end
