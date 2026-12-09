class ArtistsController < ApplicationController
  include ConcertLists

  def show
    @artist = Artist.find(params[:id])
    authorize @artist
    load_concerts(@artist.events.includes(:concert_hall))
  end
end
