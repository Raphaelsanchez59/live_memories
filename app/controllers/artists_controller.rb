class ArtistsController < ApplicationController
  include ConcertLists

  def index
  end

  def show
    @artist = Artist.find(params[:id])
    authorize @artist
    load_concerts(@artist.events.includes(:concert_hall))
  end

  def new
  end

  def create
  end

  def edit
  end

  def update
  end

  def destroy
  end
end
