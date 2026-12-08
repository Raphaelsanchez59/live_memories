import { Controller } from "@hotwired/stimulus"

// Flash message (shared/_flashes): slides in from the top (CSS), hides itself after a delay or when tapped
export default class extends Controller {
  static values = { delay: { type: Number, default: 4000 } }

  connect() {
    this.timeout = setTimeout(() => this.dismiss(), this.delayValue)
  }

  disconnect() {
    clearTimeout(this.timeout)
  }

  dismiss() {
    clearTimeout(this.timeout)
    this.element.classList.add("flash--leaving")
    // Removed once the exit animation has played (a fade with prefers-reduced-motion, so it always ends)
    this.element.addEventListener("animationend", () => this.element.remove(), { once: true })
  }
}
