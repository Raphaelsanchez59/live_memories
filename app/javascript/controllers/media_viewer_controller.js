import { Controller } from "@hotwired/stimulus"

// Affiche un souvenir en grand dans une modale Bootstrap
export default class extends Controller {
  static targets = ["body", "caption"]

  // Au clic sur une vignette : on remplit la modale avec ses infos
  open(event) {
    const { url, kind, caption } = event.currentTarget.dataset

    this.captionTarget.textContent = caption

    const element = document.createElement(kind === "video" ? "video" : "img")
    element.src = url
    element.className = "w-100 rounded"
    if (kind === "video") {
      element.controls = true
      element.autoplay = true
    } else {
      element.alt = caption
    }
    this.bodyTarget.replaceChildren(element)
  }

  // À la fermeture : on vide la modale (ça arrête aussi la vidéo)
  close() {
    this.bodyTarget.replaceChildren()
  }
}
