class UsersController < ApplicationController
  def show
    @user = User.find(params[:id])
    authorize @user

    @events = @user.events.includes(:concert_hall)
    @month = params[:month] ? Date.parse("#{params[:month]}-01") : Date.current
  end

  def avatar
    @user = User.find(params[:id])
    authorize @user

    if params[:avatar].present?
      @user.avatar.attach(params[:avatar])
      redirect_to user_path(@user), notice: "Photo de profil mise à jour."
    else
      redirect_to user_path(@user), alert: "Aucune image reçue."
    end
  end
end
