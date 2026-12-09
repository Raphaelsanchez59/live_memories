# Abonnements : s'abonner / se désabonner depuis le profil d'un autre membre
class FollowsController < ApplicationController
  before_action :set_user

  # POST /users/:user_id/follow
  def create
    @follow = current_user.active_follows.new(followed: @user)
    authorize @follow
    @follow.save
    redirect_back fallback_location: user_path(@user), status: :see_other
  end

  # DELETE /users/:user_id/follow
  def destroy
    # find_by (sans !) : au 2e clic rapide, c'est déjà supprimé → on ne fait rien, sans erreur (#159)
    @follow = current_user.active_follows.find_by(followed: @user)
    if @follow
      authorize @follow
      @follow.destroy
    else
      skip_authorization
    end
    redirect_back fallback_location: user_path(@user), status: :see_other
  end

  private

  def set_user
    @user = User.find(params[:user_id])
  end
end
