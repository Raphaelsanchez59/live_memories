import { Controller } from "@hotwired/stimulus"
import { canGoBackInApp } from "controllers/internal_history"

// Chat d'un concert : mes messages à droite, défilement auto, Entrée pour envoyer
export default class extends Controller {
  static targets = ["list", "message"]
  static values = { currentUserId: Number }

  connect() {
    this.scrollToBottom()
  }

  // Appelé automatiquement pour chaque message affiché (au chargement ET en temps réel)
  messageTargetConnected(element) {
    document.getElementById("messages_empty")?.remove() // premier message : on retire "Personne n'a encore écrit"
    if (Number(element.dataset.authorId) === this.currentUserIdValue) {
      element.classList.add("justify-content-end", "is-mine") // is-mine : utilisé par le style des messages privés
      const bubble = element.querySelector(".chat-bubble")
      bubble?.classList.remove("bg-secondary-subtle", "text-body") // ?. : un message avec seulement une photo n'a pas de bulle
      bubble?.classList.add("bg-success", "text-white")
    }
    this.scrollToBottom()
  }

  // Entrée = envoyer ; Maj + Entrée = retour à la ligne
  // Rien à envoyer (texte vide et pas de photo) : on ne fait rien, pas d'erreur affichée (#215)
  send(event) {
    if (event.shiftKey) return

    event.preventDefault()
    const form = event.target.form
    const fileInput = form.querySelector('input[type="file"]')
    const hasFile = fileInput && fileInput.files.length > 0
    if (event.target.value.trim() === "" && !hasFile) return

    form.requestSubmit()
  }

  // Flèche ← : vrai retour arrière (sinon "Retour" de la page concert renverrait au chat)
  back(event) {
    if (canGoBackInApp()) {
      event.preventDefault()
      window.history.back()
    }
  }

  scrollToBottom() {
    if (this.hasListTarget) {
      this.listTarget.scrollTop = this.listTarget.scrollHeight
    }
  }
}
