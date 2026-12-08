// app/javascript/controllers/media_editor_controller.js
import { Controller } from "@hotwired/stimulus"
import Cropper from "cropperjs"

// ⚠️ Garde ces valeurs cohérentes avec MediaProcessor::FILTERS (côté Ruby)
const FILTERS = {
  none:     "none",
  bw:       "grayscale(1)",
  sepia:    "sepia(0.8)",
  vintage:  "sepia(0.4) contrast(1.1) saturate(1.3) hue-rotate(-10deg)",
  cool:     "saturate(1.1) hue-rotate(15deg) brightness(1.05)",
  warm:     "sepia(0.25) saturate(1.4) brightness(1.05)",
  contrast: "contrast(1.4) saturate(1.2)"
}

export default class extends Controller {
  static targets = [
    "input", "editor",
    "imageBox", "image",
    "videoBox", "video",
    "start", "end", "startLabel", "endLabel",
    "startField", "endField", "filterField"
  ]

  // Page edit : URL du média déjà enregistré + son type ("image" ou "video")
  static values = { url: String, type: String }

  connect() {
    this.filterName = "none"
    this.cropper = null
    this.processed = false
    this.dirty = false

    if (this.urlValue) this.#loadExisting()
  }

  disconnect() { this.#reset() }

  // ── 1a. Nouveau média : l'utilisateur choisit un fichier ────────
  pick() {
    this.#reset()
    const file = this.inputTarget.files[0]
    if (!file) return

    this.originalFile = file
    this.objectUrl = URL.createObjectURL(file)
    this.editorTarget.hidden = false

    if (file.type.startsWith("image/")) this.#setupImage(this.objectUrl)
    else if (file.type.startsWith("video/")) this.#setupVideo(this.objectUrl)
  }

  // ── 1b. Média existant : on charge directement son URL ──────────
  #loadExisting() {
    this.originalFile = { name: "media" }
    this.editorTarget.hidden = false
    if (this.typeValue === "video") this.#setupVideo(this.urlValue)
    else this.#setupImage(this.urlValue, true)
  }

  // ── 2. Filtres ──────────────────────────────────────────────────
  filter(event) {
    this.filterName = event.params.name
    this.dirty = true
    const css = FILTERS[this.filterName] || "none"
    this.editorTarget.style.setProperty("--media-filter", css)
    this.videoTarget.style.filter = css
    this.filterFieldTarget.value = this.filterName
  }

  // ── 3. Recadrage (images) ───────────────────────────────────────
  ratio(event) {
    this.dirty = true
    this.cropper?.setAspectRatio(event.params.ratio || NaN)
  }

  rotate() {
    this.dirty = true
    this.cropper?.rotate(90)
  }

  // ── 4. Découpe (vidéos) ─────────────────────────────────────────
  trim(event) {
    let start = parseFloat(this.startTarget.value)
    let end = parseFloat(this.endTarget.value)
    const min = 0.5

    if (end - start < min) {
      if (event.target === this.startTarget) start = Math.max(0, end - min)
      else end = Math.min(this.duration, start + min)
      this.startTarget.value = start
      this.endTarget.value = end
    }

    this.startFieldTarget.value = start.toFixed(2)
    this.endFieldTarget.value = end.toFixed(2)
    this.startLabelTarget.textContent = this.#fmt(start)
    this.endLabelTarget.textContent = this.#fmt(end)
    this.videoTarget.currentTime = event.target === this.endTarget ? Math.max(start, end - 1) : start
  }

  // ── 5. Soumission : on "cuit" l'image seulement si elle a été modifiée ──
  submit(event) {
    if (!this.cropper || this.processed || !this.dirty) return
    event.preventDefault()

    // requestSubmit() perd le bouton cliqué : on recopie son nom/valeur (ex. "publish")
    const submitter = event.submitter
    if (submitter?.name) {
      const hidden = document.createElement("input")
      hidden.type = "hidden"
      hidden.name = submitter.name
      hidden.value = submitter.value
      this.element.appendChild(hidden)
    }

    const cropped = this.cropper.getCroppedCanvas({ maxWidth: 2400, maxHeight: 2400 })
    const out = document.createElement("canvas")
    out.width = cropped.width
    out.height = cropped.height
    const ctx = out.getContext("2d")
    ctx.filter = FILTERS[this.filterName] || "none"
    ctx.drawImage(cropped, 0, 0)

    out.toBlob((blob) => {
      const name = this.originalFile.name.replace(/\.\w+$/, "") + ".jpg"
      const dt = new DataTransfer()
      dt.items.add(new File([blob], name, { type: "image/jpeg" }))
      this.inputTarget.files = dt.files
      this.processed = true
      this.element.requestSubmit()
    }, "image/jpeg", 0.9)
  }

  // ── privé ───────────────────────────────────────────────────────
  #setupImage(src, crossOrigin = false) {
    this.imageBoxTarget.hidden = false
    // Média Cloudinary : CORS requis pour pouvoir exporter le canvas
    if (crossOrigin) this.imageTarget.crossOrigin = "anonymous"
    this.imageTarget.onload = () => {
      this.cropper = new Cropper(this.imageTarget, {
        viewMode: 1, autoCropArea: 1, background: false, responsive: true,
        checkCrossOrigin: false,
        cropend: () => { this.dirty = true }
      })
    }
    this.imageTarget.src = src
  }

  #setupVideo(src) {
    this.videoBoxTarget.hidden = false
    const video = this.videoTarget
    video.onloadedmetadata = () => {
      this.duration = video.duration
      ;[this.startTarget, this.endTarget].forEach((r) => { r.min = 0; r.max = this.duration; r.step = 0.1 })
      this.startTarget.value = 0
      this.endTarget.value = this.duration
      this.startFieldTarget.value = ""
      this.endFieldTarget.value = ""
      this.startLabelTarget.textContent = this.#fmt(0)
      this.endLabelTarget.textContent = this.#fmt(this.duration)
    }
    video.ontimeupdate = () => {
      const start = parseFloat(this.startTarget.value || 0)
      const end = parseFloat(this.endTarget.value || video.duration)
      if (video.currentTime >= end) { video.currentTime = start }
    }
    video.src = src
  }

  #reset() {
    this.cropper?.destroy()
    this.cropper = null
    this.processed = false
    this.dirty = false
    if (this.objectUrl) { URL.revokeObjectURL(this.objectUrl); this.objectUrl = null }
    if (this.hasEditorTarget) {
      this.editorTarget.hidden = true
      this.editorTarget.style.removeProperty("--media-filter")
    }
    if (this.hasImageBoxTarget) this.imageBoxTarget.hidden = true
    if (this.hasVideoBoxTarget) this.videoBoxTarget.hidden = true
    if (this.hasVideoTarget) { this.videoTarget.removeAttribute("src"); this.videoTarget.style.filter = "" }
    if (this.hasFilterFieldTarget) this.filterFieldTarget.value = "none"
    this.filterName = "none"
  }

  #fmt(s) {
    const m = Math.floor(s / 60)
    const sec = (s % 60).toFixed(1).padStart(4, "0")
    return `${m}:${sec}`
  }
}
