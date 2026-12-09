import { Controller } from "@hotwired/stimulus"

// v1.28.0 (Ss::ButtonComponent(busy:), par do SsButton(loading:)): o botão de enviar que fica ocupado também
// fora do Turbo (form com data-turbo="false", como uma prévia que responde 200 a um POST). Quando o form sai por
// este botão (e ninguém cancelou o envio, ex. o ss-validate), o form ganha aria-busy (o CSS da gem trava todos
// os botões de enviar dele, sem duplo envio) e o botão ganha aria-busy, aria-disabled, o texto de espera
// (label-value) e, no quadro seguinte, disabled (o nome e o valor do botão já foram no envio). Voltar pelo
// histórico (bfcache) devolve o botão como estava.
// v1.38.0: erro de rede no envio pelo Turbo (turbo:fetch-request-error no form) também devolve o botão e o form
// ao normal (o aviso "Sem conexão" é do ss_net_controller.js).
export default class extends Controller {
  static values = { label: String }

  connect() {
    this.form = this.element.form
    this.onSubmit = (e) => this.submit(e)
    this.onShow = () => this.reset()
    this.form?.addEventListener("submit", this.onSubmit)
    this.form?.addEventListener("turbo:fetch-request-error", this.onShow)
    window.addEventListener("pageshow", this.onShow)
  }

  disconnect() {
    clearTimeout(this.timer)
    this.form?.removeEventListener("submit", this.onSubmit)
    this.form?.removeEventListener("turbo:fetch-request-error", this.onShow)
    window.removeEventListener("pageshow", this.onShow)
  }

  submit(event) {
    if (event.defaultPrevented || event.submitter !== this.element) return
    const text = this.element.querySelector("span:not(.ss-icon)")
    if (text && this.labelValue) { this.original = text.textContent; text.textContent = this.labelValue }
    this.form.setAttribute("aria-busy", "true")
    this.element.setAttribute("aria-busy", "true")
    this.element.setAttribute("aria-disabled", "true")
    this.timer = setTimeout(() => { this.element.disabled = true })
  }

  reset() {
    clearTimeout(this.timer)
    if (!this.element.hasAttribute("aria-busy")) return
    const text = this.element.querySelector("span:not(.ss-icon)")
    if (text && this.original != null) text.textContent = this.original
    this.form?.removeAttribute("aria-busy")
    this.element.removeAttribute("aria-busy")
    this.element.removeAttribute("aria-disabled")
    this.element.disabled = false
  }
}
