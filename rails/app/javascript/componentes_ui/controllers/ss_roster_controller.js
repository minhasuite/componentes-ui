import { Controller } from "@hotwired/stimulus"

// Ss::RosterGridComponent (v1.22, par do SsRosterGrid). No celular, pick() abre a lista do dia tocado na faixa
// (aria-pressed na pílula, hidden nos painéis); ← → andam pela faixa. Dentro de um <turbo-frame>, se a troca de
// período falhar (rede, erro do servidor, página sem o frame), mostra a frase de erro com "Tentar de novo", que
// recarrega o frame (ou a página).
export default class extends Controller {
  static targets = ["pill", "panel", "error"]

  connect() {
    this.frame = this.element.closest("turbo-frame")
    // v1.40.0: ssNetHandled = o aviso global de rede (ss_net) não repete o erro que a grade já mostra.
    this.fail = (e) => { e.ssNetHandled = true; if (e.type === "turbo:frame-missing") e.preventDefault(); this.showError() }
    this.frame?.addEventListener("turbo:fetch-request-error", this.fail)
    this.frame?.addEventListener("turbo:frame-missing", this.fail)
  }

  disconnect() {
    this.frame?.removeEventListener("turbo:fetch-request-error", this.fail)
    this.frame?.removeEventListener("turbo:frame-missing", this.fail)
  }

  showError() { if (this.hasErrorTarget) this.errorTarget.hidden = false }

  retry() {
    if (this.frame?.src) { this.frame.reload() } else { window.location.reload() }
  }

  pick(e) { this.select(e.currentTarget.dataset.day) }

  select(day) {
    this.pillTargets.forEach((p) => {
      const on = p.dataset.day === day
      p.setAttribute("aria-pressed", on ? "true" : "false")
      p.tabIndex = on ? 0 : -1
      if (on) p.scrollIntoView({ block: "nearest", inline: "nearest" })
    })
    this.panelTargets.forEach((s) => { s.hidden = s.dataset.day !== day })
  }

  key(e) {
    if (!["ArrowLeft", "ArrowRight"].includes(e.key)) return
    const i = this.pillTargets.findIndex((p) => p.getAttribute("aria-pressed") === "true")
    const next = this.pillTargets[Math.max(0, Math.min(this.pillTargets.length - 1, i + (e.key === "ArrowRight" ? 1 : -1)))]
    if (!next) return
    e.preventDefault()
    this.select(next.dataset.day)
    next.focus()
  }
}
