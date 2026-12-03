class ConcertHallsController < ApplicationController
  include ConcertLists

  def index
  end

  def show
    @concert_hall = ConcertHall.find(params[:id])
    authorize @concert_hall
    load_concerts(@concert_hall.events.includes(event_artists: :artist))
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
