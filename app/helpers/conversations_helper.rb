module ConversationsHelper
  # "Raphaël", "Raphaël et Léa", "Raphaël, Léa et Max"
  def people_sentence(users)
    users.map(&:nickname).to_sentence(two_words_connector: " et ", last_word_connector: " et ")
  end

  # Heure courte façon Instagram : "maintenant", "5 min", "3 h", "2 j", puis la date
  def short_time_ago(time)
    seconds = Time.current - time
    if seconds < 60 then "maintenant"
    elsif seconds < 3600 then "#{(seconds / 60).floor} min"
    elsif seconds < 86_400 then "#{(seconds / 3600).floor} h"
    elsif seconds < 7 * 86_400 then "#{(seconds / 86_400).floor} j"
    else l(time.to_date, format: "%d/%m")
    end
  end
end
