module CalendarHelper
  # Couleur du badge d'un concert dans le calendrier, selon sa date
  def calendar_event_class(event)
    if event.date < Date.current
      "text-bg-secondary" # passé : gris
    elsif event.date == Date.current
      "text-bg-warning"   # aujourd'hui : jaune
    else
      "text-bg-success"   # à venir : vert
    end
  end

  # Texte du badge : "20:30 · La Fabrique Sonore" (ou juste la salle si pas d'heure)
  def calendar_event_label(event)
    [event.start_time&.strftime("%H:%M"), event.concert_hall.name].compact.join(" · ")
  end
end
