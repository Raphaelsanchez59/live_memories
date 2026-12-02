class Users::MediaController < ApplicationController
  # Supprime un souvenir depuis la galerie du profil
  def destroy
    # Uniquement parmi MES médias : impossible de supprimer celui d'un autre
    @media = current_user.media.find(params[:id])
    authorize @media

    @media.destroy
    redirect_to user_path(current_user), notice: "Souvenir supprimé.", status: :see_other
  end
end
