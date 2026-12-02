import { Controller } from "@hotwired/stimulus"

// Envoie le formulaire automatiquement quand un filtre change
export default class extends Controller {
  // Listes déroulantes : envoi immédiat
  submit() {
    this.element.requestSubmit()
  }

  // Champ de recherche : on attend que l'utilisateur arrête de taper (300 ms)
  debounce() {
    clearTimeout(this.timeout)
    this.timeout = setTimeout(() => this.submit(), 300)
  }
}
