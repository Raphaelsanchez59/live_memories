import { Controller } from "@hotwired/stimulus"

// Filtre une liste pendant la frappe (ex. : boîte de réception des messages)
// Chaque élément porte data-text : le texte dans lequel on cherche (sans accents ni majuscules)
export default class extends Controller {
  static targets = ["input", "item", "empty"]

  filter() {
    const query = this.normalize(this.inputTarget.value)
    let visible = 0

    this.itemTargets.forEach((item) => {
      const match = this.normalize(item.dataset.text).includes(query)
      item.classList.toggle("d-none", !match)
      if (match) visible++
    })

    if (this.hasEmptyTarget) this.emptyTarget.classList.toggle("d-none", visible > 0)
  }

  // "Raphaël" et "raphael" doivent se trouver : minuscules, sans accents
  normalize(text) {
    return (text || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "")
  }
}
