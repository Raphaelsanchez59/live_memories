import { Controller } from "@hotwired/stimulus"

// Custom video player for the media show page: a tap on the video plays/pauses it,
// and the controls (play, progress, sound, fullscreen) use the site's theme instead of the browser's.
export default class extends Controller {
  static targets = ["video", "overlay", "playIcon", "progress", "time", "soundIcon"]

  connect() {
    this.update()
    this.progress()
  }

  toggle() {
    const video = this.videoTarget
    if (video.paused) {
      video.play().catch(() => {})
    } else {
      video.pause()
    }
  }

  toggleSound() {
    this.videoTarget.muted = !this.videoTarget.muted
  }

  seek() {
    const video = this.videoTarget
    if (Number.isFinite(video.duration)) video.currentTime = (this.progressTarget.value / 100) * video.duration
  }

  fullscreen() {
    const video = this.videoTarget
    if (video.requestFullscreen) {
      video.requestFullscreen()
    } else if (video.webkitEnterFullscreen) {
      video.webkitEnterFullscreen() // iPhone Safari
    }
  }

  // play / pause / volumechange: keep the icons in sync with the video
  update() {
    const video = this.videoTarget
    this.swapIcon(this.playIconTarget, video.paused, "fa-play", "fa-pause")
    this.swapIcon(this.soundIconTarget, video.muted, "fa-volume-xmark", "fa-volume-high")
    this.overlayTarget.classList.toggle("d-none", !video.paused)
  }

  // timeupdate / loadedmetadata: move the progress bar and the time
  progress() {
    const video = this.videoTarget
    if (!video.duration) return

    // Durée inconnue (Infinity : vidéo sans durée enregistrée, ex. : filmée avec la caméra de l'appli) : temps écoulé seul
    if (!Number.isFinite(video.duration)) {
      this.timeTarget.textContent = this.format(video.currentTime)
      return
    }

    this.progressTarget.value = (video.currentTime / video.duration) * 100
    this.timeTarget.textContent = `${this.format(video.currentTime)} / ${this.format(video.duration)}`
  }

  swapIcon(icon, condition, iconIfTrue, iconIfFalse) {
    icon.classList.toggle(iconIfTrue, condition)
    icon.classList.toggle(iconIfFalse, !condition)
  }

  format(seconds) {
    const minutes = Math.floor(seconds / 60)
    const rest = Math.floor(seconds % 60).toString().padStart(2, "0")
    return `${minutes}:${rest}`
  }
}
