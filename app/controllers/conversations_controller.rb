# Messagerie privée : boîte de réception, conversation, bouton "Message", groupes, accepter / refuser une demande
class ConversationsController < ApplicationController
  before_action :set_conversation, only: [:show, :media, :details, :update, :add_members, :toggle_admin, :typing, :leave, :destroy, :accept, :decline]

  # GET /conversations : boîte de réception (onglets Messages / Demandes)
  def index
    conversations = policy_scope(Conversation).includes(:users, :conversation_participants).order(updated_at: :desc)
    @requests, @conversations = conversations.partition { |conversation| conversation.participant_for(current_user)&.pending? }
    @requests.select! { |conversation| conversation.group? || conversation.direct_messages.exists? }
    @conversations.select! { |conversation| conversation.group? || conversation.direct_messages.exists? } # à deux sans message : pas affichée (un groupe, si)
  end

  # GET /conversations/:id : la conversation ; l'ouvrir marque tout comme lu
  def show
    authorize @conversation
    @participant = @conversation.participant_for(current_user)
    @participant.mark_read!
    @messages = @conversation.direct_messages.includes(:user).with_attached_file.order(:created_at)
  end

  # GET /conversations/:id/media : toutes les photos et vidéos partagées, de la plus récente à la plus ancienne
  def media
    authorize @conversation
    @medias = @conversation.direct_messages.includes(:user).with_attached_file.order(created_at: :desc).select { |message| message.file.attached? }
  end

  # GET /conversations/new : formulaire "Nouveau groupe" (membres choisis parmi mes abonnés et abonnements)
  def new
    authorize Conversation
    @candidates = (current_user.following + current_user.followers).uniq.sort_by { |user| user.nickname.downcase }
  end

  # POST /conversations?user_id=12 : bouton "Message" d'un profil (conversation à deux)
  # POST /conversations avec group[user_ids][] : nouveau groupe
  def create
    authorize Conversation
    return create_group if params[:group].present?

    other = User.find(params[:user_id])
    return redirect_to user_path(other), alert: "Tu ne peux pas t'écrire à toi-même." if other == current_user

    conversation = Conversation.direct_between(current_user, other) || Conversation.start_direct!(current_user, other)
    redirect_to conversation_path(conversation)
  end

  # POST /conversations/:id/typing : "X est en train d'écrire…" (même mécanisme que le chat de la tribu)
  def typing
    authorize @conversation
    Turbo::StreamsChannel.broadcast_append_to(
      @conversation, target: "typing_events",
      html: helpers.tag.div(nil, data: { typing_target: "event", user_id: current_user.id, nickname: current_user.nickname })
    )
    head :no_content
  end

  # PATCH /conversations/:id/accept : j'accepte la demande de message / l'invitation au groupe
  def accept
    authorize @conversation
    @conversation.participant_for(current_user).update!(status: "accepted")
    redirect_to conversation_path(@conversation), notice: "Demande acceptée : vous pouvez discuter."
  end

  # DELETE /conversations/:id/decline : je refuse
  # À deux : la conversation est supprimée. En groupe : je la quitte seulement
  def decline
    authorize @conversation
    if @conversation.conversation_participants.count <= 2
      @conversation.destroy
    else
      @conversation.participant_for(current_user).destroy
    end
    redirect_to conversations_path, notice: "Demande refusée.", status: :see_other
  end

  # GET /conversations/:id/details : membres, renommer, ajouter, quitter, supprimer
  def details
    authorize @conversation
    @members = @conversation.conversation_participants.includes(:user).order(:id)
    member_ids = @members.map(&:user_id)
    @candidates = (current_user.following + current_user.followers).uniq
                                                                    .reject { |user| member_ids.include?(user.id) }
                                                                    .sort_by { |user| user.nickname.downcase }
  end

  # PATCH /conversations/:id : renommer le groupe
  def update
    authorize @conversation
    @conversation.update(title: params.dig(:conversation, :title).to_s.strip.presence)
    redirect_to details_conversation_path(@conversation), notice: "Nom du groupe mis à jour."
  end

  # POST /conversations/:id/add_members : ajouter des membres (Amis acceptés directement, les autres invités)
  def add_members
    authorize @conversation
    members = User.where(id: Array(params[:user_ids]).compact_blank).to_a
    @conversation.add_members!(current_user, members)
    redirect_to details_conversation_path(@conversation), notice: "Membres ajoutés : les invitations sont envoyées."
  end

  # PATCH /conversations/:id/toggle_admin?user_id=12 : nommer / retirer un admin (il en reste toujours au moins un)
  def toggle_admin
    authorize @conversation
    participant = @conversation.conversation_participants.find_by!(user_id: params[:user_id])
    if participant.user == @conversation.creator
      redirect_to details_conversation_path(@conversation), alert: "Le créateur du groupe reste admin."
    elsif participant.admin? && @conversation.conversation_participants.where(admin: true).count == 1
      redirect_to details_conversation_path(@conversation), alert: "Il faut au moins un admin dans le groupe."
    else
      participant.update!(admin: !participant.admin?)
      message = participant.admin? ? "est maintenant admin." : "n'est plus admin."
      redirect_to details_conversation_path(@conversation), notice: "#{participant.user.nickname} #{message}"
    end
  end

  # DELETE /conversations/:id/leave : quitter un groupe (supprimé s.il ne reste qu.une personne)
  def leave
    authorize @conversation
    @conversation.participant_for(current_user).destroy
    @conversation.destroy if @conversation.conversation_participants.reload.count < 2
    @conversation.ensure_admin! unless @conversation.destroyed? # le dernier admin est parti : le plus ancien membre le devient
    redirect_to conversations_path, notice: "Tu as quitté le groupe.", status: :see_other
  end

  # DELETE /conversations/:id : supprimer la conversation et ses messages, pour tout le monde
  def destroy
    authorize @conversation
    @conversation.destroy
    redirect_to conversations_path, notice: "Conversation supprimée.", status: :see_other
  end

  private

  # Au moins 2 autres membres, sinon c'est une conversation à deux
  def create_group
    members = User.where(id: Array(params.dig(:group, :user_ids)).compact_blank).where.not(id: current_user.id).to_a
    if members.size < 2
      redirect_to new_conversation_path, alert: "Choisis au moins 2 personnes pour créer un groupe."
    else
      conversation = Conversation.start_group!(current_user, members, title: params.dig(:group, :title))
      redirect_to conversation_path(conversation), notice: "Groupe créé : les invitations sont envoyées."
    end
  end

  # Conversation supprimée, ou que j'ai quittée / refusée (ex. bouton retour du téléphone) : retour à Messages
  def set_conversation
    @conversation = Conversation.find_by(id: params[:id])
    return if @conversation&.participant?(current_user)

    redirect_to conversations_path, alert: "Cette conversation n'existe plus ou tu n'en fais plus partie.",
                                    status: :see_other
  end
end
