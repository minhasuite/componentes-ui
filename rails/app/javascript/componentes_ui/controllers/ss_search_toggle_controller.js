import { Controller } from "@hotwired/stimulus"

// Busca que abre a partir da lupa (v1.101.0, Ss::FilterInputComponent(collapsible: true); par do
// SsSearchField(collapsible: true)). Só abre e fecha: quem filtra continua sendo o ss-filter, que não muda.
//   <div class="ss-search ss-filter-input is-collapsible" data-controller="ss-search-toggle" data-state="closed"
//        data-action="focusout->ss-search-toggle#blur">
//     <button type="button" aria-expanded="false" aria-controls="…" data-ss-search-toggle-target="button"
//             data-action="ss-search-toggle#open">lupa</button>
//     <input data-ss-search-toggle-target="input"
//            data-action="input->ss-filter#apply keydown.esc->ss-search-toggle#esc keydown.esc->ss-filter#clear">
// - open: data-state="open" (o CSS alarga a caixa) e o foco no campo.
// - Esc em dois tempos: vem antes do ss-filter#clear e lê o valor antes dele. Com texto, não faz nada (o clear
//   limpa e mantém o foco); vazio, fecha, devolve o foco à lupa e corta o clear (que voltaria o foco ao campo).
// - Saiu o foco para fora do componente com o campo vazio: fecha. Com texto: fica aberta.
// v1.107.0 · submit (data-ss-search-toggle-submit-value="true", o name: do componente): a busca vai ao servidor num
// <form> GET e não há ss-filter. O Esc com texto fica aqui: limpa o campo e fica aberta; se o campo nasceu com valor
// (o value do servidor, defaultValue), limpar também envia o formulário, para a lista voltar inteira. Vazio, como antes.
// O "/" da moldura (ss-shell, v1.73.0) abre a caixa fechada pela lupa (o mesmo open) quando ela tem data-ss-search.
export default class extends Controller {
  static targets = ["button", "input"]
  static values = { submit: Boolean }

  connect() { this.#set(this.inputTarget.value !== "" || this.element.dataset.state === "open") }

  open() {
    this.#set(true)
    this.inputTarget.focus()
  }

  esc(event) {
    if (this.element.dataset.state !== "open") return
    if (this.inputTarget.value !== "") {
      if (this.submitValue) this.#clear(event)
      return
    }
    event.stopImmediatePropagation()
    this.#set(false)
    this.buttonTarget.focus()
  }

  blur(event) {
    if (event.relatedTarget && this.element.contains(event.relatedTarget)) return
    if (this.inputTarget.value === "") this.#set(false)
  }

  #clear(event) {
    event.preventDefault()
    const input = this.inputTarget
    input.value = ""
    input.dispatchEvent(new Event("input", { bubbles: true }))
    if (input.defaultValue !== "" && input.form) input.form.requestSubmit()
  }

  #set(open) {
    this.element.dataset.state = open ? "open" : "closed"
    this.buttonTarget.setAttribute("aria-expanded", String(open))
    // Aberta, o Tab vai direto ao campo (a lupa continua clicável para voltar ao campo).
    if (open) this.buttonTarget.tabIndex = -1
    else this.buttonTarget.removeAttribute("tabindex")
  }
}
