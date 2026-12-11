import { Controller } from "@hotwired/stimulus"

// Ss::DialogComponent (v0.15): o <dialog> genérico com conteúdo num turbo-frame. Abre quando um
// link carrega o frame dele ou por <button data-ss-dialog-open="id">; Esc, X e clique no fundo
// fecham (saída animada pelo .is-closing). Envio que deu certo fecha (closeOnSubmit) e
// [data-ss-dialog-close] na resposta do frame também. JS: elemento.ssDialog.open()/.close().
//
// v0.18: data-ss-dialog-keep-open no form/botão não fecha ao salvar e marca "algo salvo" (fechar
// depois recarrega a página de trás; [data-ss-dialog-refresh] ou [data-modal-refresh-on-close] na
// resposta também); turbo:frame-missing fecha e segue a URL; clique num [data-ss-dialog-dismiss]
// fecha; global (frame do layout): abre quando o frame enche, fecha quando esvazia, limpa ao fechar.
//
// v1.19.1: aberto sozinho ao carregar (open: true, ex. Ss::NewsDialogComponent), o foco inicial (o [autofocus]) fica
// sem o anel até a primeira tecla: sem interação na página o navegador trata esse foco como :focus-visible e o anel
// (2 px + 2 px de afastamento) deixava o botão focado 8 px mais alto que o vizinho no rodapé. O foco continua lá
// (Enter fecha, o leitor anuncia); a primeira tecla devolve o anel (data-ss-quiet-focus sai).
//
// v1.39.0: com um form[data-controller~=ss-dirty] sujo dentro (ss_form_with(dirty: true)), Esc, X, clique no fundo,
// um [data-ss-dialog-dismiss] e o close (ss-dialog#close, elemento.ssDialog.close()) perguntam "Descartar alterações?"
// na caixa da suíte (Ss::ConfirmDialogComponent do layout; window.confirm de reserva). Confirmar fecha e descarta;
// recusar deixa aberto com os dados. O Cancelar marcado ([data-ss-dirty-discard], o do Ss::FormActionsComponent)
// descarta sem perguntar. Não perguntam: o envio que deu certo, [data-ss-dialog-close] na resposta, o cache do
// Turbo, o frame-missing e o frame global esvaziado pelo app. Esc vem pelo keydown (o cancel do <dialog> no Chrome
// deixa de ser cancelável no segundo Esc sem interação, e fecharia sujo sem perguntar). O keydown é ouvido no
// documento, para valer também com o foco fora do <dialog> (no body); a tecla dentro de outro <dialog> aberto (a
// própria caixa da pergunta) fica com ele.
// v1.53.0 (modal de formulário): o foco volta ao botão/link que abriu ao fechar (o <dialog> só devolve ao que estava
// focado no showModal, e o Safari não foca link clicado); ao carregar, o foco vai ao 1º campo com erro (senão ao 1º
// campo); sem cabeçalho, o nome do diálogo acompanha o 1º h1/h2 da resposta.
const reduced = () => matchMedia("(prefers-reduced-motion: reduce)").matches

export default class extends Controller {
  static targets = ["frame", "title", "subtitle"]
  static values = { open: Boolean, closeOnSubmit: { type: Boolean, default: true }, global: Boolean, clear: Boolean,
                    refresh: Boolean, followMissing: { type: Boolean, default: true },
                    discardTitle: { type: String, default: "Descartar alterações?" },
                    discardMessage: { type: String, default: "Há alterações não salvas. Descartar?" },
                    discardOk: { type: String, default: "Descartar" } }

  connect() {
    this.onClick = (e) => {
      const trigger = this.hasFrameTarget && e.target.closest?.(`[data-turbo-frame="${this.frameTarget.id}"]`)
      if (trigger && !this.element.contains(trigger)) this.pendingOpener = trigger
      const opener = e.target.closest?.(`[data-ss-dialog-open="${this.element.id}"]`)
      if (opener) { e.preventDefault(); this.open() }
    }
    this.onCancel = (e) => { e.preventDefault(); this.close() }
    this.onKey = (e) => {
      if (e.key !== "Escape" || e.defaultPrevented || !this.element.open || this.asking) return
      const other = e.target.closest?.("dialog")
      if (other && other !== this.element) return
      if (!this.dirtyForms().length) return
      e.preventDefault()
      this.close()
    }
    document.addEventListener("click", this.onClick)
    this.element.addEventListener("cancel", this.onCancel)
    document.addEventListener("keydown", this.onKey)
    this.element.ssDialog = { open: () => this.open(), close: () => this.close() }
    this.onCache = () => { if (this.element.open) this.finish({ refresh: false }) }
    document.addEventListener("turbo:before-cache", this.onCache)
    // Uma visita já em curso (redirect do envio para a página inteira) dispensa o recarregar.
    this.onVisit = () => { this.lastVisit = performance.now() }
    document.addEventListener("turbo:visit", this.onVisit)
    if (this.globalValue && this.hasFrameTarget) {
      // Frame global: o conteúdo pode chegar por link, formulário ou turbo-stream (update/replace).
      this.observer = new MutationObserver(() => this.frameChanged())
      this.observer.observe(this.frameTarget, { childList: true })
    }
    if (this.openValue) this.open({ quiet: true })
    else if (this.globalValue && this.frameFilled()) this.open()
  }

  disconnect() {
    document.removeEventListener("click", this.onClick)
    document.removeEventListener("turbo:before-cache", this.onCache)
    document.removeEventListener("turbo:visit", this.onVisit)
    this.element.removeEventListener("cancel", this.onCancel)
    document.removeEventListener("keydown", this.onKey)
    this.observer?.disconnect()
    clearTimeout(this.closeTimer)
    this.wake()
    delete this.element.ssDialog
  }

  open({ quiet = false } = {}) {
    clearTimeout(this.closeTimer)
    this.element.classList.remove("is-closing")
    if (this.element.open) return
    const active = document.activeElement
    this.opener = this.pendingOpener?.isConnected ? this.pendingOpener : (active && active !== document.body && !this.element.contains(active) ? active : null)
    this.pendingOpener = null
    if (quiet) this.quiet()
    this.element.showModal()
  }

  // Anel do foco inicial guardado até a primeira tecla (ver o topo).
  quiet() {
    this.wake()
    this.element.setAttribute("data-ss-quiet-focus", "")
    this.onWake = () => this.wake()
    document.addEventListener("keydown", this.onWake, true)
  }

  wake() {
    if (this.onWake) document.removeEventListener("keydown", this.onWake, true)
    this.onWake = null
    this.element.removeAttribute("data-ss-quiet-focus")
  }

  // Fechar pedido pela pessoa (Esc, X, fundo, dismiss, ss-dialog#close, ssDialog.close()): com form sujo, pergunta.
  close(event) {
    event?.preventDefault?.()
    if (!this.element.open || this.element.classList.contains("is-closing") || this.asking) return
    const forms = this.dirtyForms()
    if (!forms.length) return this.shut()
    this.asking = true
    this.askDiscard().then((ok) => {
      this.asking = false
      if (!ok) return
      forms.forEach((f) => f.ssDirty?.discard({ reset: true }))
      this.shut()
    })
  }

  dirtyForms() {
    return [...this.element.querySelectorAll("form[data-controller~='ss-dirty']")].filter((f) => f.ssDirty?.dirty())
  }

  askDiscard() {
    const msg = this.discardMessageValue
    const box = document.querySelector('[data-controller~="ss-confirm-dialog"]')
    if (box?.ssConfirm) return box.ssConfirm(msg, { title: this.discardTitleValue, ok: this.discardOkValue, tone: "warn" })
    return Promise.resolve(window.confirm(msg))
  }

  // Fecha sem perguntar (envio certo, resposta que pede fechar, frame esvaziado, ou depois da pergunta).
  shut() {
    const dialog = this.element
    if (!dialog.open || dialog.classList.contains("is-closing")) return
    if (reduced()) return this.finish()
    dialog.classList.add("is-closing")
    const onEnd = (e) => { if (e.target === dialog) done() }
    const done = () => {
      clearTimeout(this.closeTimer)
      dialog.removeEventListener("animationend", onEnd)
      if (dialog.classList.contains("is-closing")) this.finish()
    }
    dialog.addEventListener("animationend", onEnd)
    this.closeTimer = setTimeout(done, 280)
  }

  finish({ refresh: allowRefresh = true } = {}) {
    this.element.classList.remove("is-closing")
    this.wake()
    const visiting = performance.now() - (this.lastVisit ?? -1e9) < 1500
    const refresh = allowRefresh && !visiting && (this.saved || !!this.element.querySelector("[data-ss-dialog-refresh], [data-modal-refresh-on-close]"))
    this.saved = false
    // Fechou: o que estava no form deixa de ser "alteração" (sem aviso preso se o form fica no DOM).
    this.element.querySelectorAll("form[data-controller~='ss-dirty']").forEach((f) => f.ssDirty?.discard())
    if (this.element.open) this.element.close()
    if (this.clearValue && this.hasFrameTarget) {
      this.clearing = true
      this.frameTarget.replaceChildren()
      this.frameTarget.removeAttribute("src")
      this.clearing = false
    }
    const back = this.opener
    this.opener = null
    if (!refresh && back?.isConnected) back.focus({ preventScroll: true })
    this.dispatch("closed", { prefix: "ss-dialog", detail: { refresh } })
    if (refresh) window.Turbo ? window.Turbo.visit(window.location.href, { action: "replace" }) : window.location.reload()
  }

  // Frame global: abre quando enche, fecha quando esvazia (o app limpou o frame).
  frameChanged() {
    if (this.clearing) return
    if (this.frameFilled()) this.open()
    else if (this.element.open) this.shut()
  }

  frameFilled() {
    return this.hasFrameTarget && [...this.frameTarget.childNodes].some((n) => n.nodeType === 1 || n.textContent.trim())
  }

  // Resposta sem o frame (redirect para uma página inteira): fecha e segue a URL.
  missing(event) {
    if (!this.followMissingValue || !this.hasFrameTarget || event.target !== this.frameTarget) return
    event.preventDefault()
    const url = event.detail?.response?.url
    this.element.removeAttribute("aria-busy")
    this.finish({ refresh: false })
    if (url) window.Turbo ? window.Turbo.visit(url) : (window.location.href = url)
  }

  // Clique num [data-ss-dialog-dismiss] dentro (Cancelar do rodapé, X da resposta): fecha.
  // ([data-ss-dialog-close] é outra coisa: na resposta do frame, pede para fechar ao carregar.)
  // v1.39.0: o dismiss marcado com [data-ss-dirty-discard] (Cancelar) descarta sem perguntar; os outros perguntam.
  closer(event) {
    const el = event.target.closest?.("[data-ss-dialog-dismiss]")
    if (!el || !this.element.contains(el) || el.matches("[data-action*='ss-dialog#close']")) return
    if (!el.matches("[data-ss-dirty-discard]")) return this.close(event)
    event.preventDefault()
    this.shut()
  }

  loading(event) {
    if (this.hasFrameTarget && event.target === this.frameTarget) { this.element.setAttribute("aria-busy", "true"); this.open() }
  }

  loaded(event) {
    if (!this.hasFrameTarget || event.target !== this.frameTarget) return
    this.element.removeAttribute("aria-busy")
    const f = this.frameTarget
    const head = f.querySelector("[data-dialog-title]") || (f.dataset.dialogTitle ? f : null)
    if (head && this.hasTitleTarget) this.titleTarget.textContent = head.dataset.dialogTitle
    const sub = f.querySelector("[data-dialog-subtitle]") || (f.dataset.dialogSubtitle !== undefined ? f : null)
    if (sub && this.hasSubtitleTarget) { this.subtitleTarget.textContent = sub.dataset.dialogSubtitle; this.subtitleTarget.hidden = !sub.dataset.dialogSubtitle }
    if (f.querySelector("[data-ss-dialog-close]")) return this.shut()
    if (!this.hasTitleTarget) {
      const h = f.querySelector("h1, h2")
      if (h) this.element.setAttribute("aria-label", h.textContent.trim())
    }
    const field = "input:not([type=hidden]):not([disabled]), select:not([disabled]), textarea:not([disabled])"
    ;(f.querySelector(`[aria-invalid="true"]:is(${field})`) || f.querySelector(`[autofocus], ${field}`))?.focus()
  }

  submitted(event) {
    if (!event.detail?.success || !this.element.contains(event.target)) return
    const form = event.target
    const submitter = event.detail?.formSubmission?.submitter
    const keep = form.hasAttribute?.("data-ss-dialog-keep-open") || submitter?.hasAttribute?.("data-ss-dialog-keep-open")
    if (keep || !this.closeOnSubmitValue) { this.saved = this.saved || keep || this.refreshValue; return }
    if (this.refreshValue) this.saved = true
    this.shut()
  }

  backdrop(event) {
    if (event.target !== this.element) return
    const r = this.element.getBoundingClientRect()
    const inside = event.clientX >= r.left && event.clientX <= r.right && event.clientY >= r.top && event.clientY <= r.bottom
    if (!inside) this.close()
  }
}
