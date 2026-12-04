// app/javascript/controllers/carousel_video_controller.js
import { Controller } from "@hotwired/stimulus"

// Instagram-like carousel previews: only the video of the visible slide plays (muted, looped),
// the others are paused and muted again. Wired to Bootstrap's "slid.bs.carousel" (fired once the new slide is active).
export default class extends Controller {
  static targets = ["video", "soundButton"]

  connect() {
    const phone = window.matchMedia("(max-width: 767.98px)").matches

    // touch: false on phone, otherwise Bootstrap catches the swipe and blocks the native scroll
    this.carousel = Carousel.getOrCreateInstance(this.element, { ride: false, touch: !phone })

    if (phone) {
      this.observeVideos()
    } else {
      this.playActive()
    }
  }

  disconnect() {
    this.observer?.disconnect()
    this.carousel?.dispose()
  }

  // Phone: no "slid.bs.carousel" event with native scroll, so play the video that is on screen
  observeVideos() {
    this.observer = new IntersectionObserver((entries) => {
      entries.forEach(({ target: video, isIntersecting }) => {
        if (isIntersecting) {
          video.play().catch(() => {})
        } else {
          video.pause()
          this.setMuted(video, true)
        }
      })
    }, { threshold: 0.6 }) // "visible" = at least 60% of the video on screen

    this.videoTargets.forEach((video) => this.observer.observe(video))
  }

  playActive() {
    this.videoTargets.forEach((video) => {
      if (video.closest(".carousel-item").classList.contains("active")) {
        video.play().catch(() => {}) // the browser may refuse autoplay (e.g. power saving): ignore it
      } else {
        video.pause()
        this.setMuted(video, true) // leaving a slide always cuts its sound
      }
    })
  }

  toggleSound(event) {
    const video = event.currentTarget.closest(".carousel-item").querySelector("video")
    this.setMuted(video, !video.muted)
  }

  setMuted(video, muted) {
    video.muted = muted

    const button = video.closest(".carousel-item").querySelector("[data-carousel-video-target='soundButton']")
    if (!button) return

    button.setAttribute("aria-label", muted ? "Activer le son" : "Couper le son")
    const icon = button.querySelector("i")
    icon.classList.toggle("fa-volume-xmark", muted)
    icon.classList.toggle("fa-volume-high", !muted)
  }
}
