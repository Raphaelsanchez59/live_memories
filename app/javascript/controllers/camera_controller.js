import { Controller } from "@hotwired/stimulus"

// Appareil photo dans l'app (card "Maintenant") :
// - demande l'autorisation d'utiliser la caméra (fenêtre du navigateur)
// - affiche la caméra en plein écran, on peut prendre plusieurs photos à la suite
// - les photos restent en mémoire (this.photos) pour le futur "brouillon"
// - si la caméra n'est pas disponible : on retombe sur le sélecteur de fichier du téléphone
export default class extends Controller {
  static targets = ["overlay", "video", "thumbs", "count", "fallback", "error"]

  connect() {
    this.photos = []
    this.facing = "environment" // caméra arrière par défaut
  }

  disconnect() {
    this.stopStream()
  }

  // Clic sur le bouton rouge
  async open() {
    this.errorTarget.classList.add("d-none")

    // Navigateur sans accès caméra (ou page en HTTP) : sélecteur de fichier classique
    if (!navigator.mediaDevices?.getUserMedia) {
      this.fallbackTarget.click()
      return
    }

    try {
      await this.startStream() // c'est ici que le navigateur demande l'autorisation
      this.overlayTarget.classList.remove("d-none")
      document.body.style.overflow = "hidden" // empêche la page de défiler derrière
    } catch (error) {
      this.showError(error)
    }
  }

  // Démarre (ou redémarre) la caméra demandée
  async startStream() {
    this.stopStream()
    this.stream = await navigator.mediaDevices.getUserMedia({
      video: { facingMode: { ideal: this.facing }, width: { ideal: 1920 }, height: { ideal: 1080 } },
      audio: false
    })
    this.videoTarget.srcObject = this.stream
    // Caméra avant : on affiche l'image en miroir, comme un selfie
    this.videoTarget.style.transform = this.facing === "user" ? "scaleX(-1)" : ""
    await this.videoTarget.play()
  }

  stopStream() {
    this.stream?.getTracks().forEach((track) => track.stop()) // éteint vraiment la caméra
    this.stream = null
  }

  // Bouton "retourner" : caméra avant ↔ arrière
  async flip() {
    this.facing = this.facing === "environment" ? "user" : "environment"
    try {
      await this.startStream()
    } catch (error) {
      this.showError(error)
    }
  }

  // Déclencheur : on "photographie" l'image de la vidéo dans un canvas
  capture() {
    const video = this.videoTarget
    const canvas = document.createElement("canvas")
    canvas.width = video.videoWidth
    canvas.height = video.videoHeight
    canvas.getContext("2d").drawImage(video, 0, 0)

    canvas.toBlob((blob) => {
      this.photos.push(blob)
      this.addThumbnail(blob)
      this.flash()
    }, "image/jpeg", 0.9)
  }

  // Miniature de la photo prise, en bas de l'écran
  addThumbnail(blob) {
    const img = document.createElement("img")
    img.src = URL.createObjectURL(blob)
    img.alt = `Photo ${this.photos.length}`
    img.className = "rounded border border-light flex-shrink-0"
    img.style.cssText = "width: 56px; height: 56px; object-fit: cover;"
    this.thumbsTarget.prepend(img)
    this.countTarget.textContent = this.photos.length
  }

  // Petit flash blanc pour montrer que la photo est prise
  flash() {
    this.overlayTarget.animate([{ backgroundColor: "#fff" }, { backgroundColor: "#000" }], { duration: 150 })
  }

  // Fermer : on éteint la caméra et on prévient le reste de l'app des photos prises
  close() {
    this.stopStream()
    this.overlayTarget.classList.add("d-none")
    document.body.style.overflow = ""
    this.dispatch("captured", { detail: { photos: this.photos } })
  }

  showError(error) {
    const message = error.name === "NotAllowedError"
      ? "Accès à l'appareil photo refusé. Autorise-le dans les réglages du navigateur."
      : "Impossible d'ouvrir l'appareil photo sur cet appareil."
    this.errorTarget.textContent = message
    this.errorTarget.classList.remove("d-none")
  }
}
