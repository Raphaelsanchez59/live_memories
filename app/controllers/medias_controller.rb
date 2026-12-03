class MediasController < ApplicationController
  before_action :set_event, only: [:new, :create, :edit, :update, :destroy]
  before_action :set_media, only: [:show, :edit, :update, :destroy]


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
    @media = @event.medias.build(media_params)
    @media.user = current_user
    authorize @media
    if @media.save
      redirect_to event_media_path(@event, @media)
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize @media
  end

  def update
    authorize @media

    if @media.update(media_params)
      redirect_to event_media_path(@event)
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize @media

    @media.destroy
    redirect_to event_path(@event), notice: "Media supprimée !"

  end

  private

  def set_event
    @event = Event.find(params[:event_id])
  end

  def set_media
    @media = Media.find(params[:id])
  end

  def media_params
    params.require(:media).permit(:title, :name, :content, :media_type, :duration, :event_id, :file)
  end

end
