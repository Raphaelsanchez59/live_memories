// Flèches retour (back, viewer#close, chat#back) : savoir si "page précédente" reste dans Live Memories.
// history.length compte aussi les pages des autres sites (WhatsApp, Google…) : arrivé par un lien partagé,
// la flèche ramenait sur ce site. On note donc, pour cet onglet, qu'on a déjà navigué dans l'appli (#154).
const KEY = "lm:internal-navigation"

// Appelée à chaque changement de page Turbo (voir application.js)
export function rememberInternalNavigation() {
  try { sessionStorage.setItem(KEY, "1") } catch { /* navigation privée : stockage bloqué */ }
}

// Oui seulement si on a déjà navigué dans l'appli ET qu'il y a une page précédente
export function canGoBackInApp() {
  try {
    return sessionStorage.getItem(KEY) === "1" && window.history.length > 1
  } catch {
    return false
  }
}
