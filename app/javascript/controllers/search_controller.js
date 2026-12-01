import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "results"]
  static values = { url: String }

  connect() {
    this.timeout = null
  }

  search() {
    clearTimeout(this.timeout)

    this.timeout = setTimeout(() => {
      const query = this.inputTarget.value.trim()

      if (!query) {
        this.resultsTarget.innerHTML = ""
        return
      }

      const separator = this.urlValue.includes("?") ? "&" : "?"
      const fetchUrl = `${this.urlValue}${separator}q=${encodeURIComponent(query)}`

      fetch(fetchUrl, {
        headers: {
          "Accept": "text/html",
          "X-Requested-With": "XMLHttpRequest"
        }
      })
        .then((response) => response.text())
        .then((html) => {
          const parser = new DOMParser()
          const doc = parser.parseFromString(html, "text/html")
          const updatedResults = doc.querySelector("[data-search-results]")

          if (updatedResults) {
            this.resultsTarget.innerHTML = updatedResults.innerHTML
          }
        })
    }, 150)
  }
}
