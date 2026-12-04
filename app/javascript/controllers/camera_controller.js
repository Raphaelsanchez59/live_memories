import { Controller } from "@hotwired/stimulus"

// Appareil photo dans l'app : ouvre la caméra, prend des photos,
// les enregistre en brouillon sur le serveur, permet de les revoir et de les supprimer.
export default class extends Controller {
  static targets = ["overlay", "video", "thumbs", "count", "fallback", "error", "viewer", "viewerImage"]
  static values = { uploadUrl: String, draftsUrl: String }

  connect() {
    this.stream = null
    this.facing = "environment" // caméra arrière par défaut
    this.photos = []            // { url, id, thumb } pour chaque photo prise
  }

  disconnect() {
    this.stopStream()
  }

  // Bouton rouge : demande l'autorisation et ouvre la caméra en plein écran
  async open() {
    this.hideError()
    if (!navigator.mediaDevices?.getUserMedia) {
      this.fallbackTarget.click() // navigateur sans caméra : sélecteur de fichier du téléphone
      return
    }
    try {
      await this.startStream()
      this.overlayTarget.classList.remove("d-none")
      this.element.classList.add("now-card--camera-open") // la card passe au-dessus de la navbar
      document.body.style.overflow = "hidden"
    } catch (error) {
      this.showError(error)
    }
  }

  async startStream() {
    this.stopStream()
    this.stream = await navigator.mediaDevices.getUserMedia({
      video: { facingMode: { ideal: this.facing }, width: { ideal: 1920 }, height: { ideal: 1080 } },
      audio: false
    })
    this.videoTarget.srcObject = this.stream
    // Caméra avant : effet miroir, comme sur l'app photo du téléphone
    this.videoTarget.style.transform = this.facing === "user" ? "scaleX(-1)" : ""
  }

  // Éteint la caméra (le voyant de la webcam s'éteint)
  stopStream() {
    this.stream?.getTracks().forEach((track) => track.stop())
    this.stream = null
    if (this.hasVideoTarget) this.videoTarget.srcObject = null
  }

  async flip() {
    this.facing = this.facing === "environment" ? "user" : "environment"
    try {
      await this.startStream()
    } catch (error) {
      this.showError(error)
    }
  }

  // Rond blanc : prend une photo à partir de l'image vidéo
  capture() {
    const video = this.videoTarget
    if (!video.videoWidth) return

    const canvas = document.createElement("canvas")
    canvas.width = video.videoWidth
    canvas.height = video.videoHeight
    const context = canvas.getContext("2d")
    if (this.facing === "user") {
      context.translate(canvas.width, 0)
      context.scale(-1, 1)
    }
    context.drawImage(video, 0, 0)

    video.animate([{ opacity: 0.2 }, { opacity: 1 }], { duration: 200 }) // petit flash
    canvas.toBlob((blob) => { if (blob) this.addPhoto(blob) }, "image/jpeg", 0.9)
  }

  // Secours : photos choisies avec le sélecteur de fichier
  pick(event) {
    Array.from(event.target.files).forEach((file) => this.addPhoto(file))
    event.target.value = ""
  }

  addPhoto(blob) {
    const photo = { url: URL.createObjectURL(blob), id: null, thumb: null }
    this.photos.push(photo)
    photo.thumb = this.addThumbnail(photo)
    this.updateCount()
    this.upload(photo, blob)
  }

  // Envoie la photo au serveur : elle devient un brouillon
  async upload(photo, blob) {
    const data = new FormData()
    data.append("photo", blob, `photo-${Date.now()}.jpg`)
    try {
      const response = await fetch(this.uploadUrlValue, {
        method: "POST",
        headers: { "X-CSRF-Token": this.csrfToken(), "Accept": "application/json" },
        body: data
      })
      if (!response.ok) throw new Error("upload")
      photo.id = (await response.json()).id
      photo.thumb.classList.remove("opacity-50") // miniature pleine = bien enregistrée
    } catch {
      photo.thumb.classList.replace("border-light", "border-danger") // bord rouge = échec
    }
  }

  addThumbnail(photo) {
    const button = document.createElement("button")
    button.type = "button"
    button.className = "p-0 border border-2 border-light rounded-2 overflow-hidden flex-shrink-0 opacity-50"
    button.style.width = "56px"
    button.style.height = "56px"
    button.setAttribute("aria-label", "Voir la photo")
    button.innerHTML = `<img src="${photo.url}" alt="" class="w-100 h-100" style="object-fit: cover;">`
    button.addEventListener("click", () => this.view(photo))
    this.thumbsTarget.append(button)
    return button
  }

  // Clic sur une miniature : affiche la photo en grand
  view(photo) {
    this.current = photo
    this.viewerImageTarget.src = photo.url
    this.viewerTarget.classList.remove("d-none")
  }

  closeViewer() {
    this.viewerTarget.classList.add("d-none")
    this.current = null
  }

  // Supprime la photo affichée (sur le serveur et dans les miniatures)
  async remove() {
    const photo = this.current
    if (!photo) return

    if (photo.id) {
      await fetch(`${this.draftsUrlValue}/${photo.id}`, {
        method: "DELETE",
        headers: { "X-CSRF-Token": this.csrfToken(), "Accept": "application/json" }
      })
    }
    photo.thumb.remove()
    URL.revokeObjectURL(photo.url)
    this.photos = this.photos.filter((p) => p !== photo)
    this.updateCount()
    this.closeViewer()
  }

  // Croix : ferme la caméra (les photos restent enregistrées en brouillon)
  close() {
    this.stopStream()
    this.closeViewer()
    this.overlayTarget.classList.add("d-none")
    this.element.classList.remove("now-card--camera-open")
    document.body.style.overflow = ""
  }

  updateCount() {
    this.countTarget.textContent = this.photos.length
  }

  csrfToken() {
    return document.querySelector('meta[name="csrf-token"]')?.content
  }

  showError(error) {
    this.errorTarget.textContent = error?.name === "NotAllowedError"
      ? "Accès à la caméra refusé. Autorise-le dans les réglages du navigateur."
      : "Impossible d'ouvrir la caméra sur cet appareil."
    this.errorTarget.classList.remove("d-none")
  }

  hideError() {
    this.errorTarget.classList.add("d-none")
  }
}
