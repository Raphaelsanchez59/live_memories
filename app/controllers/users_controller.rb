class UsersController < ApplicationController
  include ConcertLists

  before_action :set_user, only: %i[show avatar lives app_installed theme]

  def show
    authorize @user
    load_lives

    # Parcours de fan : chiffres calculés à partir des concerts passés
    past_ids = @past_events.map(&:id)
    @stats = {
      concerts: past_ids.size,
      halls: @past_events.map(&:concert_hall_id).uniq.size,
      artists: EventArtist.where(event_id: past_ids).distinct.count(:artist_id),
      memories: @user.media.count
    }

    # Nombre de photos de l'utilisateur par concert (affiché sur les billets "Derniers lives")
    @memories_by_event = @user.media.where(event_id: past_ids).group(:event_id).count

    # Profil d'un autre membre : nos concerts en commun (à venir d'abord, puis passés)
    load_common_lives if user_signed_in? && @user != current_user

    # Galerie "Mes souvenirs" : médias du user, filtrés et triés
    @medias = filtered_medias(@user)
    # Genres proposés dans le filtre (pris dans les artistes)
    @genres = Artist.distinct.order(:genre).pluck(:genre).compact
  end

  # Page "Mes lives" : tous les concerts, onglets Passés / À venir
  def lives
    authorize @user, :show?
    load_lives
    @memories_by_event = @user.media.where(event_id: @past_events.map(&:id)).group(:event_id).count
  end

  # Appelé en arrière-plan par le Stimulus "avatar-cropper", qui recharge la page ensuite :
  # pas de redirection (fetch la suivrait en PATCH), le message s'affiche après le rechargement
  def avatar
    authorize @user
    if params[:avatar].present?
      @user.avatar.attach(params[:avatar])
      flash[:notice] = "Photo de profil mise à jour."
      head :no_content
    else
      flash[:alert] = "Aucune image reçue."
      head :unprocessable_entity
    end
  end

  # L'app a été ouverte depuis l'écran d'accueil : on retient qu'elle est installée
  # (appelé en arrière-plan par le Stimulus "install", pas de page à renvoyer)
  def app_installed
    authorize @user
    @user.update(app_installed: true)
    head :ok
  end

  # Thème de couleurs, choisi sur son profil (users/_theme_picker). Pas de message en cas de succès :
  # le changement de couleurs se voit tout de suite.
  def theme
    authorize @user
    if @user.update(params.require(:user).permit(:theme))
      redirect_to user_path(@user)
    else
      redirect_to user_path(@user), alert: "Ce thème n'existe pas."
    end
  end

  private

  def set_user
    @user = User.find(params[:id])
  end

  # Concerts du user : @upcoming_events, @past_events (plus récent d'abord)
  # et @my_event_ids (ceux qui sont aussi dans le calendrier du visiteur), voir ConcertLists
  def load_lives
    load_concerts(@user.events.includes(:concert_hall, event_artists: :artist))
  end

  # Profil d'un autre membre : nos concerts en commun (lives partagés),
  # et ses concerts à venir où le visiteur ne va pas encore (lives à partager)
  def load_common_lives
    member_events = @user.events.includes(:concert_hall, event_artists: :artist)
    my_event_ids = current_user.events.select(:id)

    # Sans date = annoncé mais pas encore programmé : compte comme à venir (comme ConcertLists).
    # PostgreSQL met les NULL à la fin d'un tri croissant.
    common = member_events.where(id: my_event_ids)
    upcoming = common.where("date IS NULL OR date >= ?", Date.current).order(:date)
    past = common.where("date < ?", Date.current).order(date: :desc)
    @common_count = common.count
    @common_events = (upcoming.to_a + past.to_a).first(2)

    to_share = member_events.where.not(id: my_event_ids).where("date IS NULL OR date >= ?", Date.current)
    @to_share_count = to_share.count
    @to_share_events = to_share.order(:date).limit(2)
  end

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
