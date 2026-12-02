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
end
