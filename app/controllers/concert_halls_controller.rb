class ConcertHallsController < ApplicationController
  include ConcertLists

  def show
    @concert_hall = ConcertHall.find(params[:id])
    authorize @concert_hall
    load_concerts(@concert_hall.events.includes(event_artists: :artist))
  end
end
