import { Controller } from "@hotwired/stimulus"

// Formulário "sujo": fica no Ss::StickyActionBarComponent (dentro do <form>) ou, desde a v1.39.0, no
// próprio <form> (ss_form_with(dirty: true)), sem efeito visual nenhum.
// Compara o form com o estado inicial; com alteração, marca form[data-dirty]
// (a barra aparece) e avisa antes de sair da página (navegador e Turbo).
// Cancelar (data-action="ss-dirty#reset") volta ao inicial; enviar libera a saída.
// always (StickyActionBarComponent(always: true)): a barra fica sempre visível; o
// "sujo" só controla o aviso ao sair. Antes da v0.22.1, voltar ao valor original
// (ou Cancelar/enviar) tirava o data-visible e a barra sumia até recarregar.
//
// v1.39.0:
// - O "sujo" é recalculado na hora de sair (beforeunload, turbo:before-visit) e de fechar o modal: valor posto
//   por JS sem evento (ex. leitura de comprovante) conta como alteração.
// - O inicial é tirado depois que os controllers do form conectaram (requestAnimationFrame): máscara e valor
//   padrão por JS não deixam o form sujo sem o usuário mexer.
// - start (data-ss-dirty-start-value, o ss_form_with põe quando o model voltou com erro): nasce sujo, e
//   voltar ao valor de agora não limpa (o que foi digitado ainda não está salvo).
// - Clique num [data-ss-dirty-discard] do form (o Cancelar do Ss::FormActionsComponent) descarta: sai sem perguntar.
// - form.ssDirty = { dirty(), discard({ reset }) }: o Ss::DialogComponent pergunta antes de fechar com ele sujo.
// - Envio que deu certo (turbo:submit-end com success) faz do estado de agora o novo inicial: um form que fica na
//   página depois de salvar (edição inline respondida por turbo_stream) volta a avisar na próxima alteração.
export default class extends Controller {
  static values = {
    message: { type: String, default: "Há alterações não salvas. Sair mesmo assim?" },
    always: { type: Boolean, default: false },
    start: { type: Boolean, default: false }
  }

  connect() {
    this.form = this.element.tagName === "FORM" ? this.element : this.element.closest("form")
    if (!this.form) return
    this.bar = this.element !== this.form
    this.initial = null
    this.start = this.startValue
    this.released = false
    this.frame = requestAnimationFrame(() => { this.frame = null; this.initial = this.snapshot(); this.refresh() })
    this.check = () => this.refresh()
    this.leaving = (e) => { if (this.dirty()) { e.preventDefault(); e.returnValue = "" } }
    this.visiting = (e) => {
      if (e.defaultPrevented || e.ssDirtyAsked || !this.dirty()) return
      e.ssDirtyAsked = true // dois forms sujos na página: uma pergunta só
      if (!confirm(this.messageValue)) e.preventDefault()
    }
    // Enviar libera a saída; o ss-validate (captura) já cancelou o envio inválido.
    this.submitted = (e) => { if (!e.defaultPrevented) { this.released = true; this.refresh() } }
    this.ended = (e) => {
      if (e.target !== this.form) return
      if (e.detail?.success) this.discard()
      else { this.released = false; this.refresh() }
    }
    this.discarding = (e) => {
      const el = e.target.closest?.("[data-ss-dirty-discard]")
      if (el && this.form.contains(el)) { this.released = true; this.refresh() }
    }
    this.form.addEventListener("input", this.check)
    this.form.addEventListener("change", this.check)
    this.form.addEventListener("submit", this.submitted)
    this.form.addEventListener("turbo:submit-end", this.ended)
    this.form.addEventListener("click", this.discarding, true)
    window.addEventListener("beforeunload", this.leaving)
    document.addEventListener("turbo:before-visit", this.visiting)
    this.api = { dirty: () => this.dirty(), discard: (opts) => this.discard(opts) }
    this.form.ssDirty = this.api
    this.refresh()
  }

  disconnect() {
    if (!this.form) return
    if (this.frame) cancelAnimationFrame(this.frame)
    this.form.removeEventListener("input", this.check)
    this.form.removeEventListener("change", this.check)
    this.form.removeEventListener("submit", this.submitted)
    this.form.removeEventListener("turbo:submit-end", this.ended)
    this.form.removeEventListener("click", this.discarding, true)
    window.removeEventListener("beforeunload", this.leaving)
    document.removeEventListener("turbo:before-visit", this.visiting)
    if (this.form.ssDirty === this.api) delete this.form.ssDirty
  }

  snapshot() {
    const data = new FormData(this.form)
    return JSON.stringify([...data.entries()].filter(([k]) => k !== "authenticity_token").map(([k, v]) => [k, v instanceof File ? v.name : v]))
  }

  // Calcula agora (não confia no último input/change) e deixa form[data-dirty] em dia.
  dirty() {
    if (!this.form) return false
    const on = !this.released && (this.start || (this.initial !== null && this.snapshot() !== this.initial))
    this.mark(on)
    return on
  }

  refresh() { this.dirty() }

  mark(on) {
    this.form.toggleAttribute("data-dirty", on)
    if (this.bar) this.element.toggleAttribute("data-visible", on || this.alwaysValue)
  }

  // Descarta (o diálogo, depois de confirmar ou ao fechar por outro caminho): o estado de agora vira o inicial;
  // reset: true volta os campos ao original antes.
  discard({ reset = false } = {}) {
    if (reset) this.form.reset()
    this.start = false
    this.released = false
    this.initial = this.snapshot()
    this.refresh()
  }

  reset(event) {
    event?.preventDefault()
    this.discard({ reset: true })
  }
}
