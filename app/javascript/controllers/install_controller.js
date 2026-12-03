import { Controller } from "@hotwired/stimulus"

// Bannière "Installer l'app" (PWA) :
// - Chrome / Edge / Android : ouvre la vraie fenêtre d'installation du navigateur
// - iPhone (Safari) : pas de fenêtre possible, on affiche la marche à suivre
// - App ouverte depuis l'écran d'accueil : on le signale au serveur, pour ne plus proposer
//   l'installation sur ce compte (utile sur iPhone, où Safari ne sait pas que l'app est installée)
const DISMISS_KEY = "lm-install-dismissed-at"
const DISMISS_DAYS = 7

// Chrome n'envoie "beforeinstallprompt" qu'UNE fois, au vrai chargement de la page.
// Avec Turbo, la bannière est recréée à chaque navigation : on garde donc l'événement ici,
// en dehors du controller, pour qu'il reste disponible d'une page à l'autre.
let deferredPrompt = null

window.addEventListener("beforeinstallprompt", (event) => {
  event.preventDefault() // on garde la fenêtre pour notre bouton
  deferredPrompt = event
  document.dispatchEvent(new CustomEvent("install:available"))
})

window.addEventListener("appinstalled", () => {
  deferredPrompt = null
  document.dispatchEvent(new CustomEvent("install:done"))
})

export default class extends Controller {
  static targets = ["button", "iosHelp"]
  static values = { installedUrl: String }

  connect() {
    // Le service worker est obligatoire pour que l'app soit installable
    if ("serviceWorker" in navigator) {
      navigator.serviceWorker.register("/service-worker")
    }

    // Lancée depuis l'écran d'accueil : l'app est installée, on le retient sur le compte
    if (window.matchMedia("(display-mode: standalone)").matches) {
      this.reportInstalled()
      return
    }

    if (this.recentlyDismissed()) return

    // iPhone / iPad : Safari ne déclenche jamais l'événement d'installation
    if (/iphone|ipad|ipod/i.test(navigator.userAgent)) {
      this.isIos = true
      this.show()
      return
    }

    // L'événement est déjà arrivé (page précédente) : on affiche tout de suite
    if (deferredPrompt) this.show()

    // Sinon, on attend qu'il arrive, et on cache la bannière une fois l'app installée
    this.onAvailable = () => this.show()
    this.onDone = () => this.hide()
    document.addEventListener("install:available", this.onAvailable)
    document.addEventListener("install:done", this.onDone)
  }

  disconnect() {
    document.removeEventListener("install:available", this.onAvailable)
    document.removeEventListener("install:done", this.onDone)
  }

  // Prévient le serveur (en arrière-plan) que l'app est installée sur ce compte
  reportInstalled() {
    if (!this.hasInstalledUrlValue) return

    const token = document.querySelector('meta[name="csrf-token"]')?.content
    fetch(this.installedUrlValue, {
      method: "PATCH",
      headers: { "X-CSRF-Token": token }
    })
  }

  async install() {
    if (this.isIos) {
      this.iosHelpTarget.classList.toggle("d-none")
      return
    }
    if (!deferredPrompt) return

    deferredPrompt.prompt() // ouvre la fenêtre d'installation du navigateur
    await deferredPrompt.userChoice
    deferredPrompt = null
    this.hide()
  }

  // "Plus tard" : on retient la date dans le navigateur et on cache la bannière
  dismiss() {
    try { localStorage.setItem(DISMISS_KEY, Date.now().toString()) } catch (e) {}
    this.hide()
  }

  recentlyDismissed() {
    try {
      const dismissedAt = Number(localStorage.getItem(DISMISS_KEY))
      return dismissedAt && Date.now() - dismissedAt < DISMISS_DAYS * 24 * 60 * 60 * 1000
    } catch (e) {
      return false
    }
  }

  show() { this.buttonTarget.classList.remove("d-none") }
  hide() { this.buttonTarget.classList.add("d-none") }
}
