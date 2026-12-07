import { Controller } from "@hotwired/stimulus"

// "X est en train d'écrire…" / "N personnes sont en train d'écrire…"
// Quand je tape : je préviens le serveur (au plus toutes les 2 secondes)
// Quand un autre tape : le serveur ajoute un petit <div> invisible dans #typing_events, on le lit puis on l'efface
export default class extends Controller {
  static targets = ["label", "event"]
  static values = { url: String, currentUserId: Number }

  connect() {
    this.typers = new Map() // id → { nickname, at }
    this.lastPing = 0
  }

  disconnect() {
    clearInterval(this.timer)
  }

  // Frappe dans le formulaire du chat
  ping(event) {
    if (!("value" in event.target)) return
    const now = Date.now()
    if (now - this.lastPing < 2000) return
    this.lastPing = now
    fetch(this.urlValue, {
      method: "POST",
      headers: { "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content }
    })
  }

  // Un "X tape" vient d'arriver en direct
  eventTargetConnected(element) {
    const id = Number(element.dataset.userId)
    const nickname = element.dataset.nickname
    element.remove()
    if (id === this.currentUserIdValue) return // c'est moi : on n'affiche rien

    this.typers.set(id, { nickname, at: Date.now() })
    this.render()
    clearInterval(this.timer)
    this.timer = setInterval(() => this.render(), 1000)
  }

  // Oublie ceux qui n'ont plus tapé depuis 3 secondes, puis met à jour le texte
  render() {
    const now = Date.now()
    for (const [id, typer] of this.typers) {
      if (now - typer.at > 3000) this.typers.delete(id)
    }

    const count = this.typers.size
    if (count === 0) {
      this.labelTarget.textContent = ""
      clearInterval(this.timer)
    } else if (count === 1) {
      this.labelTarget.textContent = `${[...this.typers.values()][0].nickname} est en train d'écrire…`
    } else {
      this.labelTarget.textContent = `${count} personnes sont en train d'écrire…`
    }
  }
}
