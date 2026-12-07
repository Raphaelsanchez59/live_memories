module ThemesHelper
  # Nom affiché et description de chaque thème (User.themes), sélecteur du profil (users/_theme_picker)
  THEME_LABELS = {
    "classic" => ["Classique", "Le vert d'origine sur fond noir"],
    "backstage" => ["Backstage", "Gris graphite, vert lumineux, titres blancs"],
    "violet_night" => ["Nuit violette", "Violet « lumière de scène »"]
  }.freeze

  # [nom, description] d'un thème
  def theme_label(theme)
    THEME_LABELS.fetch(theme)
  end
end
