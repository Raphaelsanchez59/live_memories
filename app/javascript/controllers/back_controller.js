import { Controller } from "@hotwired/stimulus"

// Bouton "Retour" : revient vraiment à la page précédente (comme la flèche du navigateur).
// Si on est arrivé directement sur la page (pas d'historique), on suit le lien en secours.
export default class extends Controller {
  go(event) {
    if (window.history.length > 1) {
      event.preventDefault()
      window.history.back()
    }
  }
}
