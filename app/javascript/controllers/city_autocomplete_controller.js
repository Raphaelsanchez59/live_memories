import { Controller } from "@hotwired/stimulus"

// Ville + code postal : suggestions de communes (API gratuite geo.api.gouv.fr)
// - on tape une ville  → suggestions, le code postal se remplit au choix
// - on tape un code postal (5 chiffres) → la ville se remplit (ou suggestions s'il y en a plusieurs)
export default class extends Controller {
  static targets = ["input", "zip", "list"]

  // Frappe dans le champ Ville
  search() {
    clearTimeout(this.timeout)
    this.zipTarget.value = "" // la ville a changé : l'ancien code postal n'est plus valable

    const query = this.inputTarget.value.trim()
    if (query.length < 2) return this.close()

    this.timeout = setTimeout(() => this.fetchCities(`nom=${encodeURIComponent(query)}`), 100)
  }

  // Frappe dans le champ Code postal : on cherche dès qu'il y a 5 chiffres
  searchByZip() {
    clearTimeout(this.timeout)

    const zip = this.zipTarget.value.trim()
    if (!/^\d{5}$/.test(zip)) return this.close()

    this.timeout = setTimeout(() => this.fetchCities(`codePostal=${zip}`, zip), 100)
  }

  // zip : le code postal tapé (recherche par code postal), sinon null
  async fetchCities(params, zip = null) {
    // Annule la requête précédente si elle n'est pas encore revenue
    this.abortController?.abort()
    this.abortController = new AbortController()

    const url = `https://geo.api.gouv.fr/communes?${params}&fields=nom,codesPostaux&boost=population&limit=5`

    try {
      const response = await fetch(url, { signal: this.abortController.signal })
      const cities = await response.json()

      // Un seul résultat pour un code postal : on remplit directement la ville
      if (zip && cities.length === 1) return this.pick(cities[0].nom, zip)

      this.show(cities, zip)
    } catch (error) {
      if (error.name !== "AbortError") this.close()
    }
  }

  // Affiche une suggestion par commune : "Lille (59000)"
  show(cities, zipTyped = null) {
    if (cities.length === 0) return this.close()

    const buttons = cities.map((city) => {
      const zip = zipTyped || city.codesPostaux[0] || ""
      const button = document.createElement("button")
      button.type = "button"
      button.className = "list-group-item list-group-item-action"
      button.textContent = zip ? `${city.nom} (${zip})` : city.nom
      button.addEventListener("mousedown", (event) => {
        event.preventDefault() // garde le focus dans le champ jusqu'au choix
        this.pick(city.nom, zip)
      })
      return button
    })

    this.listTarget.replaceChildren(...buttons)
    this.listTarget.classList.remove("d-none")
  }

  // Choix d'une suggestion : on remplit la ville et le code postal
  pick(name, zip) {
    this.inputTarget.value = name
    this.zipTarget.value = zip
    this.close()
  }

  close() {
    this.listTarget.classList.add("d-none")
    this.listTarget.replaceChildren()
  }
}
