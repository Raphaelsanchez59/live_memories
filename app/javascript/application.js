// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"
import "@popperjs/core"
import "bootstrap"

// Avant que Turbo garde une "photo" de la page (pour le retour arrière) :
// on referme les menus (offcanvas) et fenêtres (modal) Bootstrap, sinon ils réapparaissent ouverts et bloqués
document.addEventListener("turbo:before-cache", () => {
  document.querySelectorAll(".offcanvas.show, .modal.show").forEach((element) => element.classList.remove("show"))
  document.querySelectorAll(".offcanvas-backdrop, .modal-backdrop").forEach((element) => element.remove())
  document.body.classList.remove("modal-open")
  document.body.style.removeProperty("overflow")
  document.body.style.removeProperty("padding-right")
})

// Flèches retour : à chaque changement de page dans l'appli, on le note pour cet onglet (#154)
import { rememberInternalNavigation } from "controllers/internal_history"
document.addEventListener("turbo:visit", rememberInternalNavigation)
