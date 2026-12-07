import { Controller } from "@hotwired/stimulus"

// Visionneuse : ouvre une photo / vidéo en grand par-dessus la page (au lieu d'aller sur Cloudinary)
// Lien : data-action="lightbox#open" data-lightbox-src="…" data-lightbox-type="image|video"
// Fermer : croix, clic sur le fond noir, ou touche Échap
export default class extends Controller {
  static targets = ["overlay", "image", "video"]

  connect() {
    this.onKeydown = (event) => { if (event.key === "Escape") this.close() }
  }

  open(event) {
    event.preventDefault()
    const { lightboxSrc: src, lightboxType: type } = event.currentTarget.dataset
    const isVideo = type === "video"

    this.imageTarget.hidden = isVideo
    this.videoTarget.hidden = !isVideo
    if (isVideo) {
      this.videoTarget.src = src
      this.videoTarget.play().catch(() => {})
    } else {
      this.imageTarget.src = src
    }

    this.overlayTarget.hidden = false
    document.body.style.overflow = "hidden"
    document.addEventListener("keydown", this.onKeydown)
  }

  close() {
    this.videoTarget.pause()
    this.videoTarget.removeAttribute("src")
    this.overlayTarget.hidden = true
    document.body.style.overflow = ""
    document.removeEventListener("keydown", this.onKeydown)
  }

  // Clic sur le fond noir (pas sur la photo elle-même)
  backdrop(event) {
    if (event.target === this.overlayTarget) this.close()
  }

  disconnect() {
    this.close()
  }
}
