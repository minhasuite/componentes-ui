import { Controller } from "@hotwired/stimulus"
import { ssSuccess, ssSpinAngle, ssCloseArc, ssDuration } from "componentes_ui/controllers/ss_success_check_controller"
import { haptic } from "componentes_ui/controllers/ss_haptics_controller"

// Ss::MorphButtonComponent (v1.9, par do SsMorphButton). data-state: idle | running | ok | error.
// No formulário: turbo:submit-start/-end; sem Turbo, o submit mostra carregando até a página trocar.
// Progresso: direct-upload:progress (Active Storage) ou "ss-morph:progress" { value } → --v (0..1) e .is-determinate.
// type="button": "ss-morph:run" com detail.waitUntil(promise). API: el.ssMorph.start() / .succeed() / .fail() / .progress(v).
// v1.92.0: no ✓ o anel não some: congela no ângulo em que está (ou no --v), fecha até 360° e o ✓ se desenha depois;
// a volta à pílula espera o desenho (nunca antes de 1,6 s).
// v1.97.0, variante barra (.is-bar, data-variant="bar"): mesmos estados, eventos e el.ssMorph; o CSS faz a pílula virar
// a barra fina (o --v enche o .ss-morph-fill) e voltar a botão verde/vermelho com o texto curto (data-ss-morph-done-short
// e -failed-short, que o produto pode trocar antes do fim). Sem anel para fechar: o ✓ se desenha pelo CSS.
// v1.108.0: el.ssMorph.cancel() volta à pílula na hora, sem resultado (sem ✓/✗, som, vibração nem anúncio): o
// seletor de arquivo fechado sem escolher, o envio que a tela desistiu. Vale em ring e bar; em idle não faz nada;
// em ok/error antecipa a volta. Par do SsMorphController.cancel() do Flutter.
// v1.112.0: na barra com block: false, o fim alarga até caber o texto curto (o "Não deu certo" num botão "Fazer backup"
// saía cortado em "Não deu ce…") e a volta ao rótulo devolve a largura medida no começo.
export default class extends Controller {
  static targets = ["status", "doneText", "failedText"]
  static values = { label: String, loading: String, done: String, failed: String, sound: Boolean, doneShort: String, failedShort: String }

  connect() {
    this.element.ssMorph = { start: () => this.start(), succeed: () => this.end(true), fail: () => this.end(false), progress: (v) => this.progress(v) }
    // v1.108.0: volta sem resultado (par do SsMorphController.cancel()).
    this.element.ssMorph.cancel = () => this.cancel()
    this.form = this.element.form
    this.onStart = (e) => { if (this.mine(e)) this.start() }
    this.onEnd = (e) => { if (this.mine(e) && this.state === "running") this.end(!!e.detail?.success) }
    this.onSubmit = (e) => { if (!window.Turbo && (e.submitter === this.element)) this.start() }
    this.onUpload = (e) => this.progress((e.detail?.progress ?? 0) / 100)
    this.onProgress = (e) => this.progress(e.detail?.value ?? 0)
    this.form?.addEventListener("turbo:submit-start", this.onStart)
    this.form?.addEventListener("turbo:submit-end", this.onEnd)
    this.form?.addEventListener("submit", this.onSubmit)
    this.form?.addEventListener("direct-upload:progress", this.onUpload)
    this.element.addEventListener("ss-morph:progress", this.onProgress)
  }

  disconnect() {
    clearTimeout(this.back)
    this.form?.removeEventListener("turbo:submit-start", this.onStart)
    this.form?.removeEventListener("turbo:submit-end", this.onEnd)
    this.form?.removeEventListener("submit", this.onSubmit)
    this.form?.removeEventListener("direct-upload:progress", this.onUpload)
    this.element.removeEventListener("ss-morph:progress", this.onProgress)
    delete this.element.ssMorph
  }

  get state() { return this.element.dataset.state }

  // Envio do formulário deste botão (ou de qualquer botão dele, se não houver submitter).
  mine(e) {
    const s = e.detail?.formSubmission?.submitter
    return !s || s === this.element
  }

  click(e) {
    if (this.state !== "idle") { e.preventDefault(); return }
    if (this.element.type !== "button") return
    let wait = null
    const ev = new CustomEvent("ss-morph:run", { bubbles: true, cancelable: true, detail: { waitUntil: (p) => { wait = p } } })
    this.element.dispatchEvent(ev)
    if (!wait) return
    this.start()
    Promise.resolve(wait).then(() => this.end(true), () => this.end(false))
  }

  start() {
    clearTimeout(this.back)
    this.reset()
    // Mede a pílula antes de encolher (a largura anima entre dois comprimentos).
    this.idleWidth = this.element.offsetWidth
    this.element.style.setProperty("--ss-morph-w", `${this.idleWidth}px`)
    this.element.dataset.state = "running"
    this.element.classList.remove("is-determinate")
    this.element.setAttribute("aria-busy", "true")
    this.element.setAttribute("aria-disabled", "true")
    this.say(this.loadingValue)
  }

  progress(v) {
    if (this.state !== "running") return
    this.element.classList.add("is-determinate")
    this.element.style.setProperty("--v", Math.min(1, Math.max(0, Number(v) || 0)).toFixed(3))
  }

  // v1.108.0: volta à pílula sem resultado. Em idle, nada.
  cancel() {
    if (this.state === "idle") return
    clearTimeout(this.back)
    this.reset()
    const el = this.element
    if (this.idleWidth) el.style.setProperty("--ss-morph-w", `${this.idleWidth}px`)
    el.dataset.state = "idle"
    el.removeAttribute("aria-busy")
    el.removeAttribute("aria-disabled")
    el.style.removeProperty("--v")
    el.classList.remove("is-determinate")
    this.say("")
  }

  end(ok) {
    clearTimeout(this.back)
    const el = this.element
    const medium = ssDuration(el, "--ss-dur-medium", 280)
    if (ok && this.state === "running") this.closeRing(medium)
    if (ok && this.hasDoneTextTarget && this.doneShortValue) this.doneTextTarget.textContent = this.doneShortValue
    if (!ok && this.hasFailedTextTarget && this.failedShortValue) this.failedTextTarget.textContent = this.failedShortValue
    this.fitEnd(ok)
    el.dataset.state = ok ? "ok" : "error"
    el.removeAttribute("aria-busy")
    // v1.14.0: o ✓ se desenha (CSS) com a vibração de sucesso e o gancho do som (ssSuccess).
    ok ? ssSuccess(el, { sound: this.soundValue }) : haptic("error")
    this.say(ok ? this.doneValue : this.failedValue)
    // v1.92.0: o anel fecha (medium) e o ✓ se desenha (medium): a volta não corta o desenho.
    this.back = setTimeout(() => {
      if (this.idleWidth) el.style.setProperty("--ss-morph-w", `${this.idleWidth}px`)
      el.dataset.state = "idle"
      el.removeAttribute("aria-disabled")
      el.style.removeProperty("--v")
    }, Math.max(1600, ok ? 2 * medium + 400 : 0))
  }

  // v1.112.0: barra inline (block: false): o fim cabe inteiro. O texto curto fica fora do fluxo (position: absolute), então
  // a largura que ele pede é o scrollWidth dele; só alarga, nunca encolhe abaixo da pílula medida.
  fitEnd(ok) {
    const el = this.element
    if (!el.classList.contains("is-bar") || !el.closest(".ss-morph-wrap.is-inline")) return
    const span = el.querySelector(ok ? ".ss-morph-done" : ".ss-morph-fail")
    const text = span?.querySelector(ok ? ".ss-morph-done-text" : ".ss-morph-fail-text")
    if (!span || !text) return
    // O texto encolhe com reticências (overflow: hidden): a falta é o scrollWidth dele menos o que ele ocupa.
    const need = Math.ceil(span.scrollWidth + text.scrollWidth - text.clientWidth)
    if (need > (this.idleWidth || el.offsetWidth)) el.style.setProperty("--ss-morph-w", `${need}px`)
  }

  get bar() { return this.element.querySelector(".ss-morph-ring .bar") }

  // v1.92.0: congela a .bar no ângulo em que está e fecha o anel até 360° (sem fade).
  closeRing(duration) {
    const bar = this.bar
    if (!bar) return
    const det = this.element.classList.contains("is-determinate")
    const v = Math.min(1, Math.max(0, parseFloat(this.element.style.getPropertyValue("--v")) || 0))
    ssCloseArc(bar, { angle: det ? -90 : ssSpinAngle(bar, "ss-morph-spin", 0), from: det ? v * 100 : 28, full: 100, duration })
  }

  // Tira o anel fechado da última vez (antes de girar de novo).
  reset() {
    const bar = this.bar
    if (!bar) return
    bar.getAnimations?.().forEach((a) => { if (!a.animationName) a.cancel() })
    bar.style.removeProperty("rotate")
    bar.style.removeProperty("stroke-dasharray")
  }

  say(text) { if (this.hasStatusTarget) this.statusTarget.textContent = text }
}
