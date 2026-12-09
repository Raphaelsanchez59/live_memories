import { Controller } from "@hotwired/stimulus"
import { canGoBackInApp } from "controllers/internal_history"

// Bouton "Retour" : revient vraiment à la page précédente (comme la flèche du navigateur).
// Si on est arrivé directement sur la page (pas d'historique), on suit le lien en secours.
export default class extends Controller {
  go(event) {
    if (canGoBackInApp()) {
      event.preventDefault()
      window.history.back()
    }
  }
}
