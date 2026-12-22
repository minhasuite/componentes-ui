import { Controller } from "@hotwired/stimulus"

// v1.40.0: confirmação da suíte (Ss::ConfirmDialogComponent do layout, a mesma caixa do data-turbo-confirm) num form
// que vai fora do Turbo (data-turbo="false": download, página que responde 200 a um POST), onde o data-turbo-confirm
// não roda. O Ss::ButtonComponent(confirm:, form: { data: { turbo: false } }) liga sozinho; à mão:
//   <form data-turbo="false" data-controller="ss-submit-confirm" data-ss-submit-confirm-message-value="Continuar?"
//         data-ss-submit-confirm-tone-value="danger" data-ss-submit-confirm-ok-value="Gerar novo">
// Segura o envio, pergunta e, no OK, envia de novo pelo mesmo botão (requestSubmit(submitter)); Voltar não envia.
// Sem a caixa na página, cai no window.confirm (reserva).
export default class extends Controller {
  static values = { message: String, title: String, ok: String, tone: String, hold: Boolean }

  connect() {
    this.onSubmit = (e) => this.submit(e)
    this.element.addEventListener("submit", this.onSubmit)
  }

  disconnect() { this.element.removeEventListener("submit", this.onSubmit) }

  async submit(event) {
    if (this.confirmed) { this.confirmed = false; return }
    if (!this.messageValue || event.defaultPrevented) return
    event.preventDefault()
    const opts = {}
    if (this.titleValue) opts.title = this.titleValue
    if (this.okValue) opts.ok = this.okValue
    if (this.toneValue) opts.tone = this.toneValue
    if (this.holdValue) opts.hold = true // v1.88.0: segurar para confirmar
    const dialog = document.querySelector('[data-controller~="ss-confirm-dialog"]')
    const ok = dialog?.ssConfirm ? await dialog.ssConfirm(this.messageValue, opts) : window.confirm(this.messageValue)
    if (!ok) return
    this.confirmed = true
    // Fora do evento de submit que está em andamento (resposta na hora, ex. o window.confirm de reserva): o navegador
    // ignora o requestSubmit enquanto o submit anterior ainda dispara.
    const by = event.submitter?.isConnected ? event.submitter : undefined
    setTimeout(() => this.element.requestSubmit(by))
  }
}
