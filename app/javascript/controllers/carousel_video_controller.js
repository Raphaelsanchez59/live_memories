// app/javascript/controllers/carousel_video_controller.js
import { Controller } from "@hotwired/stimulus"
// The bootstrap gem's bootstrap.min.js is a UMD build, not an ES module: it has no named exports
// (`import { Carousel } from "bootstrap"` fails to load), it exposes its components on window.bootstrap.
import "bootstrap"

// Instagram-like carousel previews: only the video of the visible slide plays (muted, looped),
// the others are paused and muted again. Desktop: wired to Bootstrap's "slid.bs.carousel"
// (fired once the new slide is active); phone: native scroll + an IntersectionObserver.
export default class extends Controller {
  static targets = ["video", "soundButton", "counter"]

  connect() {
    this.phone = window.matchMedia("(max-width: 767.98px)").matches

    // touch: false on phone, otherwise Bootstrap catches the swipe and blocks the native scroll
    this.carousel = window.bootstrap.Carousel.getOrCreateInstance(this.element, { ride: false, touch: !this.phone })

    if (this.phone) {
      this.observeVideos()
      this.fitHeight() // images already in the browser cache fire no "load" event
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
    }, {
      root: this.element.querySelector(".carousel-inner"), // visible in the carousel, whatever the page scroll
      threshold: 0.6 // "visible" = at least 60% of the video in the carousel
    })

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

  // Phone: the carousel takes the height of the visible media, so a landscape photo
  // is not stuck in a frame as tall as the vertical videos (no big dark bands)
  fitHeight() {
    if (!this.phone) return

    const inner = this.element.querySelector(".carousel-inner")
    const index = Math.round(inner.scrollLeft / inner.clientWidth)
    const media = inner.querySelectorAll(".carousel-item")[index]?.querySelector("img, video")
    if (media?.offsetHeight) inner.style.height = `${media.offsetHeight}px`
  }

  // "2/5" counter: scroll position on phone, Bootstrap's active slide on desktop
  updateCounter() {
    if (!this.hasCounterTarget) return

    const inner = this.element.querySelector(".carousel-inner")
    const items = [...inner.querySelectorAll(".carousel-item")]
    const index = this.phone
      ? Math.round(inner.scrollLeft / inner.clientWidth)
      : items.findIndex((item) => item.classList.contains("active"))
    this.counterTarget.textContent = `${index + 1}/${items.length}`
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
