import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Replaces the browser's confirm() window (data-turbo-confirm on links, buttons and forms)
// with a banner in the style of the flash messages (shared/_confirm_dialog).
// Turbo calls Turbo.config.forms.confirm and waits for its promise: true = go on, false = cancel.
export default class extends Controller {
  static targets = ["box", "message"]

  connect() {
    Turbo.config.forms.confirm = (message) => this.open(message)
  }

  disconnect() {
    this.resolve?.(false)
    this.resolve = null
  }

  open(message) {
    this.messageTarget.textContent = message
    this.boxTarget.classList.remove("flash--leaving")
    this.element.showModal()
    return new Promise((resolve) => { this.resolve = resolve })
  }

  accept() {
    this.close(true)
  }

  // "Annuler" button, or the Escape key (the dialog's "cancel" event: we close it ourselves, with the animation)
  cancel(event) {
    event.preventDefault()
    this.close(false)
  }

  // A tap on the dimmed page behind the banner: the click target is then the <dialog> itself
  clickOutside(event) {
    if (event.target === this.element) this.close(false)
  }

  // The dialog was closed without us (Chrome forces it after Escape is pressed twice): it's a "no"
  closed() {
    this.resolve?.(false)
    this.resolve = null
  }

  close(answer) {
    if (!this.resolve) return

    const resolve = this.resolve
    this.resolve = null
    this.boxTarget.classList.add("flash--leaving")
    // Answer once the banner is gone: Turbo then sends the request, and the page it caches has no open dialog
    this.boxTarget.addEventListener("animationend", () => {
      this.element.close()
      resolve(answer)
    }, { once: true })
  }
}
