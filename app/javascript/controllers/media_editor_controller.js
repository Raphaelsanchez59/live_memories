// app/javascript/controllers/media_editor_controller.js
import { Controller } from "@hotwired/stimulus"
import Cropper from "cropperjs"

// ⚠️ Garde ces valeurs cohérentes avec MediaProcessor::FILTERS (côté Ruby) et les vignettes de medias/_editor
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
    this.cropping = false // refonte : pas de cadre par défaut, le bouton "Rogner" l'affiche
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

  // ── 3. Recadrage (images) — refonte ─────────────────────────────
  // "Rogner" : le cadre apparaît sur toute la photo ; glisser déplace la photo dessous, pincer / molette zoome
  startCrop() {
    if (!this.cropper) return
    this.cropping = true
    this.cropper.crop()
    this.cropper.setDragMode("move")
    // Cropper calcule le cadre avant d'avoir fini d'afficher : on le replace un instant plus tard
    requestAnimationFrame(() => this.#coverCropBox())
    this.#croppingUi(true)
  }

  // "Annuler" : on retire le cadre, rien n'est rogné
  cancelCrop() {
    if (!this.cropper) return
    this.cropping = false
    this.cropper.clear()
    this.cropper.setDragMode("none")
    this.#fitCanvas()
    this.#croppingUi(false)
  }

  // "✓ Appliquer" : la photo affichée est remplacée par le résultat du rognage (aperçu, rien n'est encore enregistré)
  applyCrop() {
    if (!this.cropper || !this.cropping) return
    const result = this.cropper.getCroppedCanvas({ maxWidth: 2400, maxHeight: 2400 }).toDataURL("image/jpeg", 0.92)
    this.cropping = false
    this.dirty = true
    this.cropper.setDragMode("none")
    this.#croppingUi(false)
    this.cropper.replace(result)
    this.element.style.setProperty("--editor-preview", `url("${result}")`) // vignettes des filtres à jour
  }

  ratio(event) {
    this.dirty = true
    this.cropper?.setAspectRatio(event.params.ratio || NaN)
    if (this.cropping) requestAnimationFrame(() => this.#coverCropBox())
  }

  rotate() {
    this.dirty = true
    if (!this.cropper) return
    // Cropper refuse de rapetisser la photo sous le cadre : on le retire avant de tourner,
    // puis on remet la photo entière et centrée (avant, elle se zoomait un peu plus à chaque tour)
    this.cropper.clear()
    this.cropper.rotate(90)
    this.#fitCanvas()
    if (this.cropping) {
      this.cropper.crop()
      requestAnimationFrame(() => this.#coverCropBox())
    }
  }

  // "↺ Réinitialiser" : retour à la photo (ou vidéo) d'origine, sans rognage, rotation, filtre ni découpe
  resetEdits() {
    this.filterName = "none"
    this.editorTarget.style.removeProperty("--media-filter")
    this.filterFieldTarget.value = "none"
    if (this.hasVideoTarget) this.videoTarget.style.filter = ""
    this.element.querySelector('input[name="editor_filter"]')?.click()
    this.element.querySelector('input[name="editor_ratio"]')?.click()

    if (this.cropper && this.originalSrc) {
      this.cropping = false
      this.#croppingUi(false)
      this.cropper.setDragMode("none")
      this.cropper.setAspectRatio(NaN)
      this.cropper.replace(this.originalSrc)
      this.element.style.setProperty("--editor-preview", `url("${this.originalSrc}")`)
    }

    if (this.duration) {
      this.startTarget.value = 0
      this.endTarget.value = this.duration
      this.startFieldTarget.value = ""
      this.endFieldTarget.value = ""
      this.startLabelTarget.textContent = this.#fmt(0)
      this.endLabelTarget.textContent = this.#fmt(this.duration)
    }

    this.dirty = false // plus rien à retoucher : à l'envoi, le fichier d'origine est gardé tel quel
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
  // Sans cadre, getCroppedCanvas renvoie la photo affichée entière (déjà rognée si "Appliquer"), tournée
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
    this.originalSrc = src // refonte : pour "Réinitialiser"
    this.element.style.setProperty("--editor-preview", `url("${src}")`) // vignettes des filtres (refonte)
    // Média Cloudinary : CORS requis pour pouvoir exporter le canvas
    if (crossOrigin) this.imageTarget.crossOrigin = "anonymous"
    this.imageTarget.onload = () => {
      // replace() ("Appliquer", "Réinitialiser") recharge l'image : Cropper existe déjà, on ne le recrée pas
      if (this.cropper) return
      this.cropper = new Cropper(this.imageTarget, {
        viewMode: 1, background: false, responsive: true,
        autoCrop: false,         // refonte : pas de cadre au départ (bouton "Rogner")
        autoCropArea: 1,         // refonte : en rognant, le cadre part de toute la photo
        dragMode: "none",        // refonte : la photo ne bouge pas tant qu'on ne rogne pas
        cropBoxMovable: true,    // refonte : glisser dans le cadre le déplace, glisser autour déplace la photo
        checkCrossOrigin: false,
        cropend: () => { this.dirty = true }
      })
    }
    this.imageTarget.src = src
  }

  // Refonte : boutons et formats du mode "Rogner" (classe is-cropping, voir pages/_editor.scss)
  #croppingUi(on) {
    this.editorTarget.classList.toggle("is-cropping", on)
  }

  // Refonte : la photo entière, centrée dans la zone (après une rotation ou en quittant le rognage)
  #fitCanvas() {
    const container = this.cropper.getContainerData()
    const image = this.cropper.getImageData()
    const turned = Math.abs(image.rotate) % 180 === 90
    const width = turned ? image.naturalHeight : image.naturalWidth
    const height = turned ? image.naturalWidth : image.naturalHeight
    const scale = Math.min(container.width / width, container.height / height)

    this.cropper.setCanvasData({
      left: (container.width - width * scale) / 2,
      top: (container.height - height * scale) / 2,
      width: width * scale
    })
  }

  // Refonte : le cadre sur toute la photo visible (Cropper respecte le format choisi)
  #coverCropBox() {
    if (!this.cropper || !this.cropping) return
    const canvas = this.cropper.getCanvasData()
    const width = canvas.width * 0.85
    const height = canvas.height * 0.85
    this.cropper.setCropBoxData({
      left: canvas.left + (canvas.width - width) / 2,
      top: canvas.top + (canvas.height - height) / 2,
      width, height
    })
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
    this.cropping = false
    this.processed = false
    this.dirty = false
    this.originalSrc = null
    if (this.objectUrl) { URL.revokeObjectURL(this.objectUrl); this.objectUrl = null }
    if (this.hasEditorTarget) {
      this.editorTarget.hidden = true
      this.editorTarget.style.removeProperty("--media-filter")
      this.editorTarget.classList.remove("is-cropping")
      this.element.style.removeProperty("--editor-preview")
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
