class ReviewsController < ApplicationController
  before_action :set_media
  before_action :set_event
  before_action :set_review, only: [:edit, :update, :destroy]
  before_action :authenticate_user!

  def show
    authorize @review
  end

  def new
    @review = Review.new
  end

  def create
    @review = @media.reviews.new(review_params)
    @review.user = current_user
    authorize @review
    if @review.save
      redirect_to event_media_path(@event, @media)
    else
      redirect_to event_media_path(@event, @media), status: :unprocessable_entity
    end
  end

  def edit
    authorize @review
  end

  def update
    authorize @review

    if @review.update(review_params)
      redirect_to event_media_path(@event, @media), notice: "Commentaire modifié !"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @event = Event.find(params[:event_id])
    @media = @event.medias.find(params[:media_id])
    @review = @media.reviews.find(params[:id])

    authorize @review

    @review.destroy

    redirect_to event_media_path(@event, @media), notice: "Commentaire supprimée !"
  end

  private

  def set_review
    @review = @media.reviews.find(params[:id])
  end


  def set_media
    @media = Media.find(params[:media_id])
  end

  def set_event
    @event = Event.find(params[:event_id])
  end

  def review_params
    params.require(:review).permit(:rating, :comment)
  end

end
