import { Controller } from "@hotwired/stimulus"

// v1.53.0 · "Mostrar senha" do f.ss_password_field(reveal: true): o olho troca o campo entre password e text, com
// aria-pressed e o rótulo "Mostrar senha"/"Ocultar senha"; o foco fica no campo e o cursor no fim. Ao enviar o form,
// a senha volta a ficar oculta (o navegador não guarda o campo como texto no histórico).
export default class extends Controller {
  static targets = ["input", "button", "show", "hide"]
  static values = { show: String, hide: String }

  connect() {
    this.onSubmit = () => this.set(false)
    this.inputTarget.form?.addEventListener("submit", this.onSubmit)
  }

  disconnect() { this.inputTarget.form?.removeEventListener("submit", this.onSubmit) }

  toggle() {
    this.set(this.inputTarget.type === "password")
    const input = this.inputTarget, fim = input.value.length
    input.focus()
    try { input.setSelectionRange(fim, fim) } catch (_) {}
  }

  set(visible) {
    this.inputTarget.type = visible ? "text" : "password"
    const label = visible ? this.hideValue : this.showValue
    this.buttonTarget.setAttribute("aria-pressed", visible ? "true" : "false")
    this.buttonTarget.setAttribute("aria-label", label)
    this.buttonTarget.title = label
    if (this.hasShowTarget) this.showTarget.hidden = visible
    if (this.hasHideTarget) this.hideTarget.hidden = !visible
  }
}
