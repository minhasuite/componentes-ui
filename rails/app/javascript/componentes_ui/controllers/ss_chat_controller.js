import { Controller } from "@hotwired/stimulus"

// Ss::ChatComponent (v0.15): rola para a última mensagem, Enter envia (Shift+Enter quebra
// linha), o campo cresce até 6 linhas, a bolha da pessoa entra na hora (echo) e o "pensando"
// fica até chegar mensagem do assistente no log (ou o envio falhar).
// v1.54.0: anexo (target file, name="files[]"; o nome aparece no target attachment e o × tira) e o envio feito pelo
// produto: todo envio dispara "ss-chat:submit" (cancelável; detail { text, files, form }). Com transport "event" o
// Turbo nunca envia (o produto ouve o evento e faz o fetch); com "turbo", preventDefault() no evento segura o Turbo.
const CLIP = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.4 11.6-9.2 9.2a6 6 0 0 1-8.5-8.5l9.2-9.2a4 4 0 0 1 5.7 5.7l-9.2 9.2a2 2 0 0 1-2.8-2.8l8.5-8.5"/></svg>'

export default class extends Controller {
  static targets = ["log", "thinking", "input", "send", "form", "empty", "file", "attachment", "fileName"]
  static values = { echo: { type: Boolean, default: true }, thinking: Boolean, transport: { type: String, default: "turbo" } }

  connect() {
    this.observer = new MutationObserver((list) => this.added(list))
    if (this.hasLogTarget) this.observer.observe(this.logTarget, { childList: true, subtree: true })
    this.scroll(false)
  }

  disconnect() { this.observer?.disconnect() }

  key(e) {
    if (e.key !== "Enter" || e.shiftKey || e.isComposing) return
    e.preventDefault()
    if (this.inputTarget.value.trim() || this.files.length) this.formTarget.requestSubmit()
  }

  get files() { return this.hasFileTarget ? [...this.fileTarget.files] : [] }

  // Anexo escolhido: o nome (ou "N arquivos") na linha acima do campo.
  picked() {
    if (!this.hasAttachmentTarget) return
    const files = this.files
    this.fileNameTarget.textContent = files.length > 1 ? files.map((f) => f.name).join(", ") : (files[0]?.name || "")
    this.attachmentTarget.hidden = !files.length
  }

  unattach() {
    if (!this.hasFileTarget) return
    this.fileTarget.value = ""
    this.picked()
    this.inputTarget.focus()
  }

  grow() {
    const el = this.inputTarget
    el.style.height = "auto"
    el.style.height = `${Math.min(el.scrollHeight, parseFloat(getComputedStyle(el).lineHeight || "20") * 6 + 24)}px`
  }

  sending(e) {
    const text = this.inputTarget.value.trim()
    const files = this.files
    if (!text && !files.length) { e.preventDefault(); return }
    if (this.transportValue === "event") e.preventDefault()
    const ev = this.dispatch("submit", { detail: { text, files, form: this.formTarget }, cancelable: true })
    if (ev.defaultPrevented) e.preventDefault()
    if (this.echoValue) this.echo(text, files)
    this.think(true)
    // O valor vai no corpo do envio (já montado, e os File ficam no detail); limpa depois que o Turbo leu o form.
    requestAnimationFrame(() => {
      this.inputTarget.value = ""
      this.grow()
      if (this.hasFileTarget && files.length) { this.fileTarget.value = ""; this.picked() }
    })
  }

  echo(text, files) {
    const b = document.createElement("div")
    b.className = "ss-bubble is-me"
    b.dataset.from = "me"
    b.dataset.echo = ""
    files.forEach((f) => {
      const row = document.createElement("span")
      row.className = "ss-bubble-file"
      row.innerHTML = CLIP
      const name = document.createElement("span")
      name.textContent = f.name
      row.append(name)
      b.append(row)
    })
    if (text) text.split(/\n{2,}/).forEach((p) => { const el = document.createElement("p"); el.textContent = p; b.append(el) })
    this.emptyTargets.forEach((x) => x.remove())
    this.logTarget.append(b)
  }

  sent(e) { if (!e.detail?.success) this.think(false) }

  added(list) {
    const ai = list.some((m) => [...m.addedNodes].some((n) => n.nodeType === 1 && !n.matches?.("[data-echo], .is-me") &&
      (n.matches?.(".ss-bubble, .ss-chat-action") || n.querySelector?.(".ss-bubble:not(.is-me), .ss-chat-action"))))
    if (ai) this.think(false)
    this.scroll(true)
  }

  get onlyEmpty() { return !!this.logTarget.querySelector(".ss-chat-empty") && !this.logTarget.querySelector(".ss-bubble, .ss-chat-action") }

  think(on) {
    if (!this.hasThinkingTarget) return
    this.thinkingTarget.hidden = !on
    if (this.hasSendTarget) this.sendTarget.toggleAttribute("aria-busy", on)
    if (on) this.scroll(true)
  }

  scroll(smooth) {
    if (!this.hasLogTarget) return
    const el = this.logTarget
    // v1.54.0: só o vazio no log (saudação e atalhos, sem mensagem): fica no topo, senão a saudação some no celular.
    if (this.onlyEmpty) { requestAnimationFrame(() => { el.scrollTop = 0 }); return }
    const behavior = smooth && !matchMedia("(prefers-reduced-motion: reduce)").matches ? "smooth" : "auto"
    requestAnimationFrame(() => {
      el.scrollTo?.({ top: el.scrollHeight, behavior })
      if (this.hasThinkingTarget && !this.thinkingTarget.hidden) this.thinkingTarget.scrollIntoView?.({ block: "nearest", behavior })
    })
  }
}
