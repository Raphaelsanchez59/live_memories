import { Controller } from "@hotwired/stimulus"

// Bouton "Installer l'app" (PWA) :
// - Chrome / Edge / Android : ouvre la vraie fenêtre d'installation du navigateur
// - iPhone (Safari) : pas de fenêtre possible, on affiche la marche à suivre
// - App déjà installée : le bouton reste caché
export default class extends Controller {
  static targets = ["button", "iosHelp"]

  connect() {
    // Le service worker est obligatoire pour que l'app soit installable
    if ("serviceWorker" in navigator) {
      navigator.serviceWorker.register("/service-worker")
    }

    // Déjà lancée en mode "app installée" : rien à proposer
    if (window.matchMedia("(display-mode: standalone)").matches) return

    // iPhone / iPad : Safari ne déclenche jamais l'événement d'installation
    if (/iphone|ipad|ipod/i.test(navigator.userAgent)) {
      this.buttonTarget.classList.remove("d-none")
      this.isIos = true
      return
    }

    // Chrome / Edge / Android : le navigateur prévient quand l'installation est possible
    this.onPrompt = (event) => {
      event.preventDefault() // on garde la fenêtre pour notre bouton
      this.deferredPrompt = event
      this.buttonTarget.classList.remove("d-none")
    }
    window.addEventListener("beforeinstallprompt", this.onPrompt)
  }

  disconnect() {
    window.removeEventListener("beforeinstallprompt", this.onPrompt)
  }

  async install() {
    if (this.isIos) {
      this.iosHelpTarget.classList.toggle("d-none")
      return
    }
    if (!this.deferredPrompt) return

    this.deferredPrompt.prompt() // ouvre la fenêtre d'installation du navigateur
    await this.deferredPrompt.userChoice
    this.deferredPrompt = null
    this.buttonTarget.classList.add("d-none")
  }
}
