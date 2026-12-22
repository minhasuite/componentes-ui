import { Controller } from "@hotwired/stimulus"
import { haptic } from "componentes_ui/controllers/ss_haptics_controller"

// Ss::ConfirmDialogComponent: a caixa de confirmação da suíte. Com global (padrão) vira o
// confirm do Turbo: todo data-turbo-confirm abre esta caixa e o envio espera a resposta
// (Promise<boolean>). Por chamada, no form/link/botão: data-turbo-confirm-title,
// data-turbo-confirm-button (texto do OK) e data-turbo-confirm-tone (default|warn|danger).
// Por JS: elemento.ssConfirm(mensagem, { title, ok, tone, hold }).then((ok) => …).
// v1.88.0: data-turbo-confirm-hold (ou hold: true) troca o OK pelo segurar (Ss::HoldToConfirmComponent, alvo
// "hold"): só confirma quando enche; o data-turbo-confirm-button vira o rótulo dele. Voltar, Esc e fora = false.
const TONES = ["default", "warn", "danger"]

export default class extends Controller {
  static targets = ["title", "text", "ok", "cancel", "hold"]
  static values = { global: { type: Boolean, default: true }, tone: { type: String, default: "default" } }

  connect() {
    // Textos do HTML (já no idioma da página): voltam a cada abertura.
    this.defaults = { title: this.titleTarget.textContent, text: this.textTarget.textContent, ok: this.okTarget.textContent, tone: this.toneValue }
    if (this.hasHoldTarget) {
      this.holdDefault = this.holdTarget.dataset.ssHoldConfirmLabelValue
      this.onHeld = (e) => { e.stopPropagation(); if (this.element.open && this.holding) this.element.close("ok") }
      this.holdTarget.addEventListener("ss-hold-confirm:confirm", this.onHeld)
    }
    this.element.ssConfirm = (message, opts = {}) => this.confirm(message, opts)
    if (this.globalValue) this.install()
  }

  disconnect() {
    delete this.element.ssConfirm
    if (this.onHeld) this.holdTarget.removeEventListener("ss-hold-confirm:confirm", this.onHeld)
    if (this.installed) this.uninstall()
    this.settle(false)
  }

  // Turbo 8: Turbo.config.forms.confirm; antes do 8.0.13: Turbo.setConfirmMethod.
  install() {
    const Turbo = window.Turbo
    if (!Turbo) return
    const fn = (message, element, submitter) => this.confirm(message, { ...this.fromData(element), ...this.fromData(submitter) })
    if (Turbo.config?.forms) {
      this.previous = Turbo.config.forms.confirm
      Turbo.config.forms.confirm = fn
    } else if (Turbo.setConfirmMethod) {
      Turbo.setConfirmMethod(fn)
    }
    this.installed = fn
  }

  uninstall() {
    const Turbo = window.Turbo
    // Só devolve o anterior se ninguém trocou depois (outra caixa no lugar desta).
    if (Turbo?.config?.forms && Turbo.config.forms.confirm === this.installed) Turbo.config.forms.confirm = this.previous
    this.installed = null
  }

  fromData(el) {
    const d = el?.dataset || {}
    const o = {}
    if (d.turboConfirmTitle) o.title = d.turboConfirmTitle
    if (d.turboConfirmButton) o.ok = d.turboConfirmButton
    if (d.turboConfirmTone) o.tone = d.turboConfirmTone
    if (d.turboConfirmHold !== undefined && d.turboConfirmHold !== "false") o.hold = true
    return o
  }

  confirm(message, opts = {}) {
    if (!this.element.isConnected) return Promise.resolve(window.confirm(message))
    this.settle(false) // uma pergunta por vez
    const o = { ...this.defaults, ...opts }
    const text = message ?? o.text ?? ""
    this.titleTarget.textContent = o.title
    this.textTarget.textContent = text
    this.textTarget.hidden = !text
    const tone = TONES.includes(o.tone) ? o.tone : "default"
    this.holding = !!o.hold && this.hasHoldTarget
    this.okTarget.hidden = this.holding
    // Aviso e perigo: o segurar em vermelho (acionar portão é aviso, com o triângulo; excluir é perigo, com a lixeira).
    if (this.holding) this.armHold(opts.ok || this.holdDefault, tone !== "default")
    else {
      this.okTarget.textContent = o.ok
      if (this.hasHoldTarget) this.holdTarget.hidden = true
    }
    TONES.forEach((t) => this.element.classList.toggle(`is-${t}`, t !== "default" && t === tone))
    this.element.returnValue = ""
    if (!this.element.open) this.element.showModal()
    return new Promise((resolve) => { this.resolver = resolve })
  }

  // O segurar volta ao começo a cada pergunta, com o rótulo e o tom dela.
  armHold(label, danger) {
    const el = this.holdTarget
    const ctrl = this.application.getControllerForElementAndIdentifier(el, "ss-hold-confirm")
    if (ctrl) { clearTimeout(ctrl.reset); cancelAnimationFrame(ctrl.frame); ctrl.pressed = false; ctrl.restore() }
    el.classList.remove("is-holding")
    el.classList.toggle("is-danger", danger)
    el.dataset.ssHoldConfirmLabelValue = label
    el.querySelectorAll(".ss-hold-base .ss-hold-text, .ss-hold-l, [data-ss-hold-confirm-target='name']").forEach((n) => { n.textContent = label })
    el.hidden = false
  }

  // close do <dialog>: OK (value=ok, ou o segurar cheio), Voltar, Esc ou clique fora.
  closed() {
    const ok = this.element.returnValue === "ok"
    // v1.9: confirmou; perigosa ou de aviso = atenção, o resto = deu certo (ss_haptics).
    if (ok && this.resolver) haptic(this.element.classList.contains("is-danger") || this.element.classList.contains("is-warn") ? "warning" : "success")
    this.settle(ok)
  }

  backdrop(event) {
    if (event.target === this.element) this.element.close("cancel")
  }

  settle(answer) {
    const r = this.resolver
    this.resolver = null
    if (r) r(answer)
  }
}
