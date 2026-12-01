class ConcertHallsController < ApplicationController
  def index
  end

  def show
    @concert_hall = ConcertHall.find(params[:id])
    authorize @concert_hall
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
