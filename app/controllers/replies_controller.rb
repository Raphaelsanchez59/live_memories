# Réponse à un commentaire (façon Instagram : un seul niveau)
# Une réponse est un Review dont la cible (reviewable) est le commentaire principal
class RepliesController < ApplicationController
  # POST /events/:event_id/medias/:media_id/reviews/:review_id/replies
  def create
    @event = Event.find(params[:event_id])
    @media = @event.medias.find(params[:media_id])
    @target = Review.for_media(@media).find(params[:review_id]) # le commentaire (ou la réponse) sur lequel on a cliqué
    @parent = @target.thread_root # on accroche toujours la réponse au commentaire principal

    @reply = @parent.reviews.new(comment: params.dig(:review, :comment), user: current_user)
    authorize @reply, :create?

    if @reply.save
      respond_to do |format|
        format.turbo_stream # replies/create.turbo_stream.erb : ajoute la réponse, vide le champ
        format.html { redirect_to event_media_path(@event, @media) }
      end
    else
      redirect_to event_media_path(@event, @media), alert: "La réponse est vide."
    end
  end
end
