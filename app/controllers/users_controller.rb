class UsersController < ApplicationController
  def show
    @user = User.find(params[:id])
    authorize @user

    @events = @user.events.includes(:concert_hall)
    @month = params[:month] ? Date.parse("#{params[:month]}-01") : Date.current
  end
end
