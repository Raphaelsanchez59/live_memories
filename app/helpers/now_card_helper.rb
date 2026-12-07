module NowCardHelper
  # On ouvre l'appareil photo 1h avant le début du concert...
  OPENING_BEFORE = 1.hour
  # ...et on le laisse ouvert 4h après (on n'a pas d'heure de fin)
  CONCERT_DURATION = 4.hours

  # Le concert du jour de l'utilisateur, ou nil
  def todays_concert_for(user)
    return nil unless user

    user.events.where(date: Date.current).order(:start_time).first
  end

  # true si on est dans le créneau où l'appareil photo est disponible
  def concert_in_progress?(event)
    return true if event.start_time.blank? # pas d'heure : toute la journée

    starts_at = concert_starts_at(event)
    Time.current.between?(starts_at - OPENING_BEFORE, starts_at + CONCERT_DURATION)
  end

  # true if the user can add memories to this concert now: it is one of their concerts, it is today,
  # and we are in the camera time slot (same rule as the REC button of the navbar)
  def camera_open_for?(event, user)
    return false unless user && event.date == Date.current

    user.calendars.exists?(event: event) && concert_in_progress?(event)
  end

  # Date + heure du concert réunies, à l'heure de Paris
  def concert_starts_at(event)
    Time.zone.parse("#{event.date} #{event.start_time.strftime('%H:%M')}")
  end

  # Message of the event card on the day of the concert (shared/_event_card)
  # "C'est le jour J, le concert commence à 20h30 !" — or just "C'est le jour J !" without a start time
  def concert_day_message(event)
    return "C'est le jour J !" if event.start_time.blank?

    "C'est le jour J, le concert commence à #{event.start_time.strftime('%Hh%M')} !"
  end
end
