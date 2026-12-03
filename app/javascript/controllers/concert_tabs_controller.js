import { Controller } from "@hotwired/stimulus"

// Onglets "À venir" / "Passés" de l'accueil :
// après un changement d'onglet, on fait défiler la page juste assez pour montrer toute la liste
export default class extends Controller {
  connect() {
    // "shown.bs.tab" contient des points : Stimulus le lirait comme un filtre clavier dans data-action,
    // donc on écoute l'événement de Bootstrap directement en JavaScript
    this.reveal = this.reveal.bind(this)
    this.element.addEventListener("shown.bs.tab", this.reveal)
  }

  disconnect() {
    this.element.removeEventListener("shown.bs.tab", this.reveal)
  }

  // "nearest" : défile le minimum nécessaire, et ne bouge pas si tout est déjà visible.
  // Les marges (scroll-margin dans la vue) tiennent compte de la barre fixe en bas de l'écran.
  reveal() {
    this.element.scrollIntoView({ behavior: "smooth", block: "nearest" })
  }
}
