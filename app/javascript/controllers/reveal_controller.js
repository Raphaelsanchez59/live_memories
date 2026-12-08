import { Controller } from "@hotwired/stimulus"

// Affiche / cache un bloc (ex. : le champ "Répondre" sous un commentaire) et place le curseur dedans
export default class extends Controller {
  static targets = ["content"]

  toggle() {
    this.contentTarget.hidden = !this.contentTarget.hidden
    if (this.contentTarget.hidden) return

    const input = this.contentTarget.querySelector("input[type=text], textarea")
    if (input) {
      input.focus()
      input.setSelectionRange(input.value.length, input.value.length) // curseur après "@pseudo "
    }
  }
}
