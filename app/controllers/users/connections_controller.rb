# Listes "Abonnés" et "Abonnements" : visibles seulement par le propriétaire du compte
# GET /users/:user_id/connections?type=followers (abonnés) ou ?type=following (abonnements)
class Users::ConnectionsController < ApplicationController
  def index
    @user = User.find(params[:user_id])
    @type = params[:type] == "following" ? "following" : "followers"
    follows = policy_scope(Follow)

    # Profil d'un autre : les nombres sont publics, mais pas les listes
    return redirect_to user_path(@user), alert: "Cette liste est privée." unless @user == current_user

    ids = if @type == "following"
            follows.where(follower: current_user).select(:followed_id)
          else
            follows.where(followed: current_user).select(:follower_id)
          end
    @users = User.where(id: ids).with_attached_avatar.order(:nickname)
  end
end
