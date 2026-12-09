import { Controller } from "@hotwired/stimulus"

// Boutons "Filmer un souvenir" (bandeau de l'accueil, page concert).
// Sur téléphone, le bouton REC de la navbar (contrôleur "camera", shared/_navbar) est visible :
// on clique dessus à notre place, la caméra de l'appli s'ouvre.
// Sur ordinateur, REC est caché (d-lg-none) : on laisse le lien faire son travail
// (page d'ajout d'un média, new_event_media_path).
export default class extends Controller {
  open(event) {
    const recButton = document.querySelector('[data-action="camera#open"]')
    // offsetParent est null quand le bouton est caché (display: none)
    if (recButton && recButton.offsetParent !== null) {
      event.preventDefault()
      recButton.click()
    }
  }
}
