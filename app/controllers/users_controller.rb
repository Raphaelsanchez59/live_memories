class UsersController < ApplicationController
  def show
    @user = User.find(params[:id])
    authorize @user
    @events = @user.events.includes(:concert_hall)
    @month = params[:month] ? Date.parse("#{params[:month]}-01") : Date.current

    # Galerie "Mes souvenirs" : médias du user, filtrés et triés
    @medias = filtered_medias(@user)
    # Genres proposés dans le filtre (pris dans les artistes)
    @genres = Artist.distinct.order(:genre).pluck(:genre).compact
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

  private

  def filtered_medias(user)
    medias = user.media.includes(event: :concert_hall, file_attachment: :blob)

    # Type de média : photo ou vidéo (d'après le type du fichier)
    if params[:kind].in?(%w[image video])
      medias = medias.joins(file_attachment: :blob)
                     .where("active_storage_blobs.content_type LIKE ?", "#{params[:kind]}/%")
    end

    # Recherche : nom de la salle ou d'un artiste du concert
    if params[:q].present?
      matching_events = Event.joins(:concert_hall).left_joins(:artists)
                             .where("concert_halls.name ILIKE :q OR artists.name ILIKE :q", q: "%#{params[:q]}%")
      medias = medias.where(event_id: matching_events.select(:id))
    end

    # Genre musical : concerts où joue un artiste de ce genre
    if params[:genre].present?
      genre_events = Event.joins(:artists).where(artists: { genre: params[:genre] })
      medias = medias.where(event_id: genre_events.select(:id))
    end

    # Tri par date du concert : récent d'abord (par défaut) ou ancien d'abord
    direction = params[:sort] == "old" ? :asc : :desc
    medias.joins(:event).merge(Event.order(date: direction)).order(created_at: direction)
  end
end
