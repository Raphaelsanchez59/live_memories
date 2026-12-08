class ReviewsController < ApplicationController
  before_action :set_media
  before_action :set_event
  before_action :set_review, only: [:show, :edit, :update, :destroy]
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
      respond_to do |format|
        format.turbo_stream
        format.html { redirect_to event_media_path(@event, @media) }
      end
    else
      render :new, status: :unprocessable_entity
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
    authorize @review

    @review.destroy
    respond_to do |format|
    format.turbo_stream
    format.html { redirect_to event_media_path(@event, @media) }
    end
  end

  private

  def set_review
    @review = Review.for_media(@media).find(params[:id]) # commentaires ET réponses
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
