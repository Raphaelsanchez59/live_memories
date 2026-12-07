# Envoyer un message privé (texte et / ou photo / vidéo)
# Le message est diffusé en direct par le modèle ; ici on vide juste le formulaire de l'expéditeur
class DirectMessagesController < ApplicationController
  def create
    @conversation = Conversation.find(params[:conversation_id])
    @direct_message = @conversation.direct_messages.new(direct_message_params.merge(user: current_user))
    authorize @direct_message

    if @direct_message.save
      @conversation.participant_for(current_user).mark_read! # mon propre message ne compte pas comme non lu
      # Demande pas encore acceptée : plus de formulaire, juste "Demande envoyée"
      partial = @conversation.can_write?(current_user) ? "direct_messages/form" : "direct_messages/pending_notice"
      render turbo_stream: [turbo_stream.remove("direct_message_hint"),
                            turbo_stream.replace("direct_message_form",
                                                partial: partial,
                                                locals: { conversation: @conversation, direct_message: DirectMessage.new })]
    else
      render turbo_stream: turbo_stream.replace("direct_message_form",
                                                partial: "direct_messages/form",
                                                locals: { conversation: @conversation, direct_message: @direct_message }),
             status: :unprocessable_entity
    end
  end

  private

  def direct_message_params
    params.require(:direct_message).permit(:content, :file)
  end
end
