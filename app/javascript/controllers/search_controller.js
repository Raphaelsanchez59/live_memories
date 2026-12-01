import { Controller } from "@hotwired/stimulus";

const MIN_LENGTH = 3;
const DEBOUNCE_DELAY = 300;

// Connects to data-controller="search"
export default class extends Controller {
  static targets = ["input", "results"];
  static values = { url: String };

  disconnect() {
    clearTimeout(this.timeout);
    this.abortController?.abort();
  }

  // Wait until the user stops typing before calling the server
  suggest() {
    clearTimeout(this.timeout);
    this.timeout = setTimeout(() => this.fetchSuggestions(), DEBOUNCE_DELAY);
  }

  async fetchSuggestions() {
    const query = this.inputTarget.value.trim();

    if (query.length < MIN_LENGTH) {
      this.close();
      return;
    }

    this.abortController?.abort();
    this.abortController = new AbortController();

    const url = `${this.urlValue}?query=${encodeURIComponent(query)}`;

    try {
      const response = await fetch(url, {
        headers: { Accept: "text/html" },
        signal: this.abortController.signal,
      });
      const html = await response.text();

      this.resultsTarget.innerHTML = html;
      this.resultsTarget.classList.remove("d-none");
    } catch (error) {
      if (error.name !== "AbortError") console.error(error);
    }
  }

  close() {
    this.resultsTarget.classList.add("d-none");
    this.resultsTarget.innerHTML = "";
  }

  closeOnClickOutside(event) {
    if (!this.element.contains(event.target)) this.close();
  }
}
