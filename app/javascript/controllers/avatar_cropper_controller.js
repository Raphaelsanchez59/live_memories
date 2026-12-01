import { Controller } from "@hotwired/stimulus"
import Cropper from "cropperjs"

// Éditeur de photo de profil : choisir, recadrer, zoomer, envoyer
export default class extends Controller {
  static targets = ["input", "image", "editor", "saveButton"]
  static values = { url: String }

  // 1. L'utilisateur a choisi un fichier : on l'affiche dans l'éditeur
  load() {
    const file = this.inputTarget.files[0]
    if (!file) return

    this.imageTarget.src = URL.createObjectURL(file)
    this.editorTarget.hidden = false
    this.saveButtonTarget.disabled = false

    if (this.cropper) this.cropper.destroy()
    this.cropper = new Cropper(this.imageTarget, {
      aspectRatio: 1,       // cadre carré (il deviendra rond sur le profil)
      viewMode: 1,          // le cadre ne sort jamais de la photo
      dragMode: "move",     // glisser déplace la photo
      autoCropArea: 1       // le cadre prend toute la place possible
    })
  }

  zoomIn() {
    this.cropper?.zoom(0.1)
  }

  zoomOut() {
    this.cropper?.zoom(-0.1)
  }

  reset() {
    this.cropper?.reset()
  }

  // 2. On découpe la zone choisie et on l'envoie au serveur
  save() {
    if (!this.cropper) return
    this.saveButtonTarget.disabled = true

    const canvas = this.cropper.getCroppedCanvas({ width: 400, height: 400 })
    canvas.toBlob((blob) => {
      const formData = new FormData()
      formData.append("avatar", blob, "avatar.jpg")

      fetch(this.urlValue, {
        method: "PATCH",
        headers: { "X-CSRF-Token": document.querySelector("meta[name='csrf-token']").content },
        body: formData
      }).then(() => window.location.reload())
    }, "image/jpeg", 0.9)
  }

  disconnect() {
    this.cropper?.destroy()
  }
}
