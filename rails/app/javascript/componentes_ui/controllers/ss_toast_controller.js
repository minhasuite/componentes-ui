import { Controller } from "@hotwired/stimulus"
import { haptic } from "componentes_ui/controllers/ss_haptics_controller"

// Aviso da pilha (Ss::ToastComponent): some sozinho, pausa com o mouse/foco,
// fecha no ×. O anel do .ss-toast-timer pausa junto (animation-play-state).
// Movimento: entra com mola (CSS); arrastar para o lado segue o dedo e, passado
// o limite (ou num peteleco), sai voando; senão volta com mola. Quando um aviso
// entra ou sai, os vizinhos deslizam para o lugar novo (FLIP) em vez de pular.
const reduced = () => matchMedia("(prefers-reduced-motion: reduce)").matches
const SPRING = "cubic-bezier(.34, 1.56, .64, 1)"
const spring = () => {
  const v = getComputedStyle(document.documentElement).getPropertyValue("--ss-bounce").trim()
  return v && CSS.supports("transition-timing-function", v) ? v : SPRING
}
const lastTop = new WeakMap() // aviso → último top medido (para o FLIP)

// Desliza os avisos de `stack` da posição antiga para a nova.
function reflow(stack, skip) {
  if (!stack) return
  const toasts = [...stack.children].filter((t) => t.classList.contains("ss-toast") && t !== skip)
  toasts.forEach((t) => {
    const top = t.getBoundingClientRect().top
    const before = lastTop.get(t)
    lastTop.set(t, top)
    if (before === undefined || reduced() || Math.abs(before - top) < 1 || !t.animate) return
    t.animate([{ transform: `translateY(${before - top}px)` }, { transform: "translateY(0)" }], { duration: 480, easing: spring(), composite: "add" })
  })
}

// v1.38.0: aviso da pilha por JS, com a marcação do Ss::ToastComponent (ícone pelo tom, texto, ×), para o erro de uma
// ação feita por fetch (edição na linha, por exemplo) no lugar do alert() do navegador:
//   import { ssToast } from "componentes_ui/controllers/ss_toast_controller"
//   ssToast("Não deu para salvar.", { tone: "bad" })   // erro: fica até fechar (sticky), role=alert
// tone: "good" | "bad" | null; sticky: padrão só no "bad". Vai para a pilha #ss-toasts (cria uma se não houver).
const CLOSE = {
  pt: "Fechar aviso",
  en: "Close notice",
  es: "Cerrar aviso"
}
const TOAST_ICONS = {
  good: '<path d="M7.5 12.5l3 3 6-6.5" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>',
  bad: '<path d="M12 7v6m0 3.5v.01" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"/>',
  info: '<path d="M12 11v6m0-9.5v.01" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"/>'
}
export function ssToast(message, { tone = null, sticky = tone === "bad", duration = 5 } = {}) {
  let stack = document.getElementById("ss-toasts")
  if (!stack) {
    stack = document.createElement("div")
    stack.id = "ss-toasts"
    stack.className = "ss-toasts"
    stack.dataset.position = "bottom-right"
    stack.setAttribute("aria-live", "polite")
    document.body.appendChild(stack)
  }
  const lang = (document.documentElement.lang || "pt").slice(0, 2).toLowerCase()
  const t = document.createElement("div")
  t.className = ["ss-toast", tone === "good" || tone === "bad" ? `is-${tone}` : null, sticky ? "is-paused" : null].filter(Boolean).join(" ")
  t.setAttribute("role", tone === "bad" ? "alert" : "status")
  t.style.setProperty("--ss-toast-d", `${duration}s`)
  t.dataset.controller = "ss-toast"
  t.dataset.ssToastDurationValue = String(duration * 1000)
  t.dataset.ssToastStickyValue = String(!!sticky)
  t.dataset.action = "mouseenter->ss-toast#pause mouseleave->ss-toast#resume focusin->ss-toast#pause focusout->ss-toast#resume"
  t.innerHTML = `<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="10" fill="currentColor" opacity=".18"/>${TOAST_ICONS[tone] || TOAST_ICONS.info}</svg>` +
    '<span class="ss-toast-msg"></span><button type="button" class="ss-toast-close" data-action="ss-toast#close">×</button>'
  t.querySelector(".ss-toast-msg").textContent = message
  t.querySelector(".ss-toast-close").setAttribute("aria-label", CLOSE[lang] || CLOSE.pt)
  stack.appendChild(t)
  return t
}

export default class extends Controller {
  static targets = ["timer"]
  static values = { duration: { type: Number, default: 5000 }, sticky: Boolean }

  connect() {
    this.stack = this.element.parentElement
    lastTop.set(this.element, this.element.getBoundingClientRect().top)
    reflow(this.stack, this.element)
    // v1.9: aviso de erro vibra (ss_haptics; só em toque, e só se o app não desligou).
    if (this.element.classList.contains("is-bad")) haptic("error")
    this.onDown = (e) => this.down(e)
    this.element.addEventListener("pointerdown", this.onDown)
    if (this.stickyValue) return
    this.left = this.durationValue
    this.resume()
  }

  disconnect() {
    clearTimeout(this.timeout)
    clearInterval(this.tick)
    this.element.removeEventListener("pointerdown", this.onDown)
  }

  pause() {
    if (this.stickyValue || !this.started) return
    clearTimeout(this.timeout)
    clearInterval(this.tick)
    this.left -= Date.now() - this.started
    this.started = null
    this.element.classList.add("is-paused")
  }

  resume() {
    if (this.stickyValue || this.started || this.dragging) return
    this.element.classList.remove("is-paused")
    this.started = Date.now()
    this.timeout = setTimeout(() => this.close(), Math.max(this.left, 0))
    if (this.hasTimerTarget) {
      this.tick = setInterval(() => {
        const s = Math.ceil((this.left - (Date.now() - this.started)) / 1000)
        this.timerTarget.textContent = Math.max(s, 0)
      }, 250)
    }
  }

  close() {
    if (this.closing) return
    this.closing = true
    clearTimeout(this.timeout)
    clearInterval(this.tick)
    if (reduced()) return this.remove()
    this.element.classList.add("is-leaving")
    this.element.addEventListener("animationend", () => this.remove(), { once: true })
    setTimeout(() => this.remove(), 400)
  }

  remove() {
    if (!this.element.isConnected) return
    // v1.9: avisa quem abriu o aviso (o ss-undoable confirma a remoção quando ele some).
    this.element.dispatchEvent(new CustomEvent("ss-toast:closed", { bubbles: true }))
    const stack = this.stack
    this.element.remove()
    reflow(stack)
  }

  // ── Arrastar para dispensar ──
  down(e) {
    if (e.button !== 0 || e.target.closest("a, button, input, form") || reduced() || this.closing) return
    this.dragging = true
    this.x0 = e.clientX
    this.dx = 0
    this.samples = [[e.timeStamp, e.clientX]]
    this.pause()
    this.element.setPointerCapture(e.pointerId)
    this.element.classList.add("is-dragging")
    this.onMove = (ev) => this.move(ev)
    this.onUp = (ev) => this.up(ev)
    this.element.addEventListener("pointermove", this.onMove)
    this.element.addEventListener("pointerup", this.onUp)
    this.element.addEventListener("pointercancel", this.onUp)
  }

  move(e) {
    this.dx = e.clientX - this.x0
    this.samples.push([e.timeStamp, e.clientX])
    if (this.samples.length > 5) this.samples.shift()
    const w = this.element.offsetWidth
    // Para a esquerda (para dentro da tela) resiste; para a direita segue o dedo.
    const x = this.dx < 0 ? this.dx * 0.35 : this.dx
    this.element.style.transform = `translateX(${x}px) rotate(${(x / w) * 4}deg)`
    this.element.style.opacity = String(Math.max(0.2, 1 - Math.abs(x) / (w * 1.1)))
  }

  up() {
    this.element.removeEventListener("pointermove", this.onMove)
    this.element.removeEventListener("pointerup", this.onUp)
    this.element.removeEventListener("pointercancel", this.onUp)
    this.element.classList.remove("is-dragging")
    this.dragging = false
    const [t0, x0] = this.samples[0]
    const [t1, x1] = this.samples[this.samples.length - 1]
    const v = (x1 - x0) / Math.max(t1 - t0, 1) // px/ms
    const w = this.element.offsetWidth
    const from = { transform: this.element.style.transform || "none", opacity: this.element.style.opacity || 1 }
    this.element.style.transform = ""
    this.element.style.opacity = ""
    if (Math.abs(this.dx) < 3) return this.resume()
    if (this.dx > w * 0.35 || v > 0.5 || this.dx < -w * 0.6 || v < -0.9) {
      // Peteleco: sai voando no sentido do gesto.
      const dir = this.dx + v * 100 < 0 ? -1 : 1
      this.closing = true
      clearTimeout(this.timeout)
      const a = this.element.animate([from, { transform: `translateX(${dir * (w + 80)}px) rotate(${dir * 6}deg)`, opacity: 0 }],
                                     { duration: 220, easing: "cubic-bezier(.2, .6, .4, 1)", fill: "forwards" })
      a.finished.then(() => this.remove(), () => this.remove())
    } else {
      // Não passou do limite: volta com mola.
      this.element.animate([from, { transform: "none", opacity: 1 }], { duration: 520, easing: spring() })
      this.resume()
    }
  }
}
