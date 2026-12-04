import { Controller } from "@hotwired/stimulus"

// Bouton "Partager" : ouvre le menu de partage du téléphone (WhatsApp, SMS, Messenger…)
// Sur un ordinateur sans ce menu : copie le lien et affiche "Lien copié"
export default class extends Controller {
  static targets = ["label"]
  static values = { url: String, title: String, text: String }

  async share() {
    const data = { title: this.titleValue, text: this.textValue, url: this.urlValue }

    if (navigator.share) {
      try {
        await navigator.share(data)
      } catch (error) {
        // AbortError : l'utilisateur a fermé le menu sans partager, ce n'est pas une erreur
        if (error.name !== "AbortError") this.copy()
      }
    } else {
      this.copy()
    }
  }

  async copy() {
    try {
      await navigator.clipboard.writeText(this.urlValue)
      this.flash("Lien copié")
    } catch {
      this.flash("Copie impossible")
    }
  }

  // Change le texte du bouton pendant 2 secondes
  flash(message) {
    const original = this.labelTarget.textContent
    this.labelTarget.textContent = message
    setTimeout(() => { this.labelTarget.textContent = original }, 2000)
  }
}
