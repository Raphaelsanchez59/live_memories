class MediasController < ApplicationController
  def index
    @medias = policy_scope(Media)
  end

  def show
    @media = Media.find(params[:id])
    authorize @media
  end

  def new
    @media = Media.new
    authorize @media
  end

  def create
    @media = Media.new(media_params)
    @media.user = current_user
    authorize @media

    if @media.save
      redirect_to @media
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @media = Media.find(params[:id])
    authorize @media
  end

  def update
    @media = Media.find(params[:id])
    authorize @media

    if @media.update(media_params)
      redirect_to @media
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @media = Media.find(params[:id])
    authorize @media

    @media.destroy
    redirect_to medias_path
  end

  private

  def media_params
    params.require(:media).permit(:title, :name, :content, :media_type, :duration, :event_id)
  end

end
