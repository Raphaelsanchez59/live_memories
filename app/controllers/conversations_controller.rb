# Messagerie privée : boîte de réception, conversation, bouton "Message", groupes, accepter / refuser une demande
class ConversationsController < ApplicationController
  before_action :set_conversation, only: [:show, :media, :accept, :decline]

  # GET /conversations : boîte de réception (onglets Messages / Demandes)
  def index
    conversations = policy_scope(Conversation).includes(:users, :conversation_participants).order(updated_at: :desc)
    @requests, @conversations = conversations.partition { |conversation| conversation.participant_for(current_user)&.pending? }
    @requests.select! { |conversation| conversation.direct_messages.exists? }
    @conversations.select! { |conversation| conversation.direct_messages.exists? } # conversation ouverte mais sans message : pas affichée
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

  def set_conversation
    @conversation = Conversation.find(params[:id])
  end
end
