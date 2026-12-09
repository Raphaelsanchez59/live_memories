import { Controller } from "@hotwired/stimulus"
import { canGoBackInApp } from "controllers/internal_history"

// Visionneuse d'un média, ouverte par-dessus la page (turbo-frame "modal", voir medias/show)
// Se ferme avec la croix, Échap ou un clic sur le fond sombre ; bloque le défilement de la page derrière
export default class extends Controller {
  connect() {
    document.body.classList.add("overflow-hidden")
  }

  disconnect() {
    document.body.classList.remove("overflow-hidden")
  }

  // Clic sur le fond sombre, pas sur la carte
  backdrop(event) {
    if (event.target === this.element) this.close()
  }

  close() {
    // L'ouverture a ajouté l'adresse du média à l'historique (turbo_action: "advance") :
    // revenir en arrière réaffiche la page d'avant, au même endroit
    if (canGoBackInApp()) {
      window.history.back()
    } else {
      this.element.remove()
      document.body.classList.remove("overflow-hidden")
    }
  }
}
