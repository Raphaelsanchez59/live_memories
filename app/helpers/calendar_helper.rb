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

  # Mini calendar (shared/_mini_calendar): CSS classes of a day, depending on today and its concerts
  def mini_calendar_day_classes(day, events)
    classes = ["mini-calendar__day"]
    classes << (day < Date.current ? "mini-calendar__day--past" : "mini-calendar__day--concert") if events.present?
    classes << "mini-calendar__day--today" if day == Date.current
    classes
  end

  # Mini calendar: "12 décembre : 20:30 · La Fabrique Sonore" (tooltip + screen readers)
  def mini_calendar_day_label(day, events)
    "#{l(day, format: '%-d %B')} : #{events.map { |event| calendar_event_label(event) }.join(', ')}"
  end
end
