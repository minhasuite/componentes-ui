import { Controller } from "@hotwired/stimulus"

// Ss::LikeButtonComponent (v1.102.0, par do SsLikeButton): toggle() inverte o aria-pressed, mantém o hidden do
// name: ("1"/"0") e dispara "ss:like-change" com detail { checked }. O nível do líquido é o --ss-like-level do CSS
// (0 ↔ 1 pelo aria-pressed, com transição: trocar no meio volta do ponto atual). .is-filling liga a onda andando só
// durante a troca; .is-live libera o pulo do fim (sem ele, a página não pula ao carregar). Reduzir movimento e
// desabilitado: troca direto, sem as classes.
const reduced = () => matchMedia("(prefers-reduced-motion: reduce)").matches

export default class extends Controller {
  static targets = ["input"]

  disconnect() { clearTimeout(this.timer) }

  toggle() {
    const el = this.element
    if (el.disabled) return
    const checked = el.getAttribute("aria-pressed") !== "true"
    if (reduced()) {
      el.classList.remove("is-live", "is-filling")
    } else {
      el.classList.add("is-live", "is-filling")
      clearTimeout(this.timer)
      const dur = parseFloat(getComputedStyle(el).getPropertyValue("--ss-like-dur")) || 700
      this.timer = setTimeout(() => el.classList.remove("is-filling"), dur)
    }
    el.setAttribute("aria-pressed", String(checked))
    if (this.hasInputTarget) this.inputTarget.value = checked ? "1" : "0"
    el.dispatchEvent(new CustomEvent("ss:like-change", { detail: { checked }, bubbles: true }))
  }
}
