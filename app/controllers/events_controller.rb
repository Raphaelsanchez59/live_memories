class EventsController < ApplicationController
  def index
  end

  def show
    @event = Event.includes(:concert_hall, event_artists: { artist: { photo_attachment: :blob } })
                  .find(params[:id])
    authorize @event
    # Headliner first, like Event#title; the headliner's photo is the page header
    @event_artists = @event.event_artists.sort_by { |event_artist| event_artist.headliner ? 0 : 1 }
    @headliner = @event_artists.first&.artist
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
