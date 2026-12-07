# Messagerie privée : boîte de réception, conversation, bouton "Message", accepter / refuser une demande
class ConversationsController < ApplicationController
  before_action :set_conversation, only: [:show, :accept, :decline]

  # GET /conversations : boîte de réception (demandes reçues en haut, puis conversations)
  def index
    conversations = policy_scope(Conversation).includes(:users, :conversation_participants).order(updated_at: :desc)
    @requests, @conversations = conversations.partition { |conversation| conversation.participant_for(current_user)&.pending? }
    # Une demande sans aucun message n'a rien à montrer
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

  # POST /conversations?user_id=12 : bouton "Message" d'un profil
  # Rouvre la conversation à deux si elle existe, sinon en commence une (demande si on n'est pas Amis)
  def create
    authorize Conversation
    other = User.find(params[:user_id])
    return redirect_to user_path(other), alert: "Tu ne peux pas t'écrire à toi-même." if other == current_user

    conversation = Conversation.direct_between(current_user, other) || Conversation.start_direct!(current_user, other)
    redirect_to conversation_path(conversation)
  end

  # PATCH /conversations/:id/accept : j'accepte la demande de message
  def accept
    authorize @conversation
    @conversation.participant_for(current_user).update!(status: "accepted")
    redirect_to conversation_path(@conversation), notice: "Demande acceptée : vous pouvez discuter."
  end

  # DELETE /conversations/:id/decline : je refuse la demande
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

  def set_conversation
    @conversation = Conversation.find(params[:id])
  end
end
