class MessagesController < ApplicationController
  before_action :set_event

  # Page du chat d'un concert
  def index
    @messages = policy_scope(Message).where(event: @event).includes(:user).order(:created_at)
  end

  def create
    @message = @event.messages.new(message_params)
    @message.user = current_user
    authorize @message

    if @message.save
      # Le message est diffusé à tout le monde par le modèle (temps réel).
      # Ici on se contente de vider le formulaire de l'expéditeur.
      render turbo_stream: turbo_stream.replace("message_form",
                                                partial: "messages/form", locals: { event: @event, message: Message.new })
    else
      render turbo_stream: turbo_stream.replace("message_form",
                                                partial: "messages/form", locals: { event: @event, message: @message }),
             status: :unprocessable_entity
    end
  end

  # POST /events/:event_id/messages/typing : "X est en train d'écrire…"
  # Diffusé en direct sur le même canal que les messages (turbo_stream_from @event). Rien n'est enregistré en base.
  def typing
    authorize Message.new(event: @event, user: current_user), :create?
    Turbo::StreamsChannel.broadcast_append_to(
      @event, target: "typing_events",
      html: helpers.tag.div(nil, data: { typing_target: "event", user_id: current_user.id, nickname: current_user.nickname })
    )
    head :no_content
  end

  private

  def set_event
    @event = Event.find(params[:event_id])
  end

  def message_params
    params.require(:message).permit(:content)
  end
end
