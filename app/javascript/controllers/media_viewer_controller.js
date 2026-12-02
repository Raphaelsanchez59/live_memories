import { Controller } from "@hotwired/stimulus"

// Affiche un souvenir en grand dans une modale Bootstrap
export default class extends Controller {
  static targets = ["body", "caption", "deleteLink", "confirm"]

  // Au clic sur une vignette : on remplit la modale avec ses infos
  open(event) {
    const { url, kind, caption, deleteUrl } = event.currentTarget.dataset

    this.captionTarget.textContent = caption

    // Bouton Supprimer : n'existe que sur son propre profil
    if (this.hasDeleteLinkTarget) {
      this.deleteLinkTarget.href = deleteUrl
      this.cancelDelete()
    }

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

  // Clic sur la poubelle : la confirmation apparaît en fondu
  askDelete() {
    this.confirmTarget.classList.add("is-open")
  }

  // Clic sur "Non" : elle disparaît en fondu
  cancelDelete() {
    this.confirmTarget.classList.remove("is-open")
  }

  // À la fermeture : on vide la modale (ça arrête aussi la vidéo)
  close() {
    this.bodyTarget.replaceChildren()
  }
}
