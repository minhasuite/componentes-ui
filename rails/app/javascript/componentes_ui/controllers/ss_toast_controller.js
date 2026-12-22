import { Controller } from "@hotwired/stimulus"
import { haptic } from "componentes_ui/controllers/ss_haptics_controller"

// Aviso da pilha (Ss::ToastComponent): some sozinho, pausa com o mouse/foco,
// fecha no ×. O anel do .ss-toast-timer pausa junto (animation-play-state).
// Movimento: entra com mola (CSS); arrastar para o lado segue o dedo e, passado
// o limite (ou num peteleco), sai voando; senão volta com mola. Quando um aviso
// entra ou sai, os vizinhos deslizam para o lugar novo (FLIP) em vez de pular.
// v1.83.0: fora do .is-inline a pilha é empilhada (v09_feedback.css): os antigos sobem (descem na pilha do topo),
// encolhem e desbotam; no máximo 3 visíveis (o 4º fecha o não sticky mais antigo, ou o mais antigo se todos forem
// sticky, com o ss-toast:closed de sempre); aviso sem ação com o mesmo texto e tom de um que está na tela não duplica:
// reinicia o tempo dele e o traz para a frente, sem reinserir o nó (o leitor de tela não anuncia de novo). Passar o
// mouse, focar ou tocar na pilha abre em lista (.is-open) e pausa todos; sair, desfocar ou tocar fora fecha e retoma.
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

// ── Pilha empilhada (v1.83.0) ──
// Os números da pilha (mesmos do SsToastStackSpec do Flutter); o CSS da gem tem os mesmos em --ss-toast-stack-*.
const STACK = { max: 3, step: 12, gap: 8, scales: [1, 0.94, 0.88], opacities: [1, 0.7, 0.4] }
const stacked = (stack) => !!stack && stack.classList.contains("ss-toasts") && !stack.classList.contains("is-inline")
let seq = 0
// Sem número ainda (inserido, o controller não ligou): conta como o mais novo.
const order = (t) => (t.dataset.ssSeq ? Number(t.dataset.ssSeq) : Number.MAX_SAFE_INTEGER)
const isToast = (t) => t.classList?.contains("ss-toast")

function spec(stack) {
  const cs = getComputedStyle(stack)
  const n = (name, d) => { const v = parseFloat(cs.getPropertyValue(name)); return Number.isFinite(v) ? v : d }
  return {
    max: n("--ss-toast-stack-max", STACK.max),
    step: n("--ss-toast-stack-step", STACK.step),
    gap: n("--ss-toast-stack-gap", STACK.gap),
    scales: [1, n("--ss-toast-stack-scale-1", STACK.scales[1]), n("--ss-toast-stack-scale-2", STACK.scales[2])],
    opacities: [1, n("--ss-toast-stack-opacity-1", STACK.opacities[1]), n("--ss-toast-stack-opacity-2", STACK.opacities[2])]
  }
}

// Os avisos que ficam (sem os que estão saindo), do mais antigo ao mais novo.
function live(stack) {
  return [...stack.children].filter((t) => isToast(t) && !t.hasAttribute("data-ss-leaving")).sort((a, b) => order(a) - order(b))
}

// Põe cada aviso no lugar: fechada, os antigos aparecem `step` acima do da frente (abaixo, na pilha do topo),
// menores e mais apagados; aberta, em lista com `gap`. O CSS desliza com a mola (direto com menos movimento).
export function layoutStack(stack) {
  if (!stacked(stack)) return
  const top = (stack.dataset.position || "").startsWith("top")
  const open = stack.classList.contains("is-open")
  const s = spec(stack)
  const items = live(stack).reverse() // do mais novo ao mais antigo
  const h0 = items[0]?.offsetHeight || 0
  let acc = 0
  items.forEach((t, d) => {
    const h = t.offsetHeight
    let ty
    let sc = 1
    let op = 1
    if (open) {
      ty = acc
      acc += h + s.gap
    } else {
      const k = Math.min(d, s.scales.length - 1)
      ty = Math.max(0, h0 + s.step * k - h)
      sc = s.scales[k]
      op = d < s.opacities.length ? s.opacities[d] : 0
    }
    t.style.setProperty("--ss-ty", `${top ? ty : -ty}px`)
    t.style.setProperty("--ss-sc", String(sc))
    t.style.setProperty("--ss-op", String(op))
    t.style.zIndex = String(100 - d)
    t.toggleAttribute("data-ss-behind", d > 0)
  })
  if (!items.length) stack.classList.remove("is-open")
}

// Fecha um aviso pelo controller dele (saída animada + ss-toast:closed); sem o controller, tira direto.
function closeEl(el, app) {
  const c = app?.getControllerForElementAndIdentifier(el, "ss-toast")
  if (c) return c.close()
  el.setAttribute("data-ss-leaving", "")
  el.dispatchEvent(new CustomEvent("ss-toast:closed", { bubbles: true }))
  el.remove()
}

// Limite de avisos visíveis: fecha o não sticky mais antigo (sem contar o que acabou de entrar); só com todos sticky,
// o mais antigo.
function enforceLimit(stack, newcomer, app) {
  const { max } = spec(stack)
  let guard = 10
  while (live(stack).length > max && guard--) {
    const pool = live(stack).filter((t) => t !== newcomer)
    const victim = pool.find((t) => t.dataset.ssToastStickyValue !== "true") || pool[0]
    if (!victim) break
    closeEl(victim, app)
  }
}

// Aviso que renova (sem ação: sem desfazer, sem botão de ação, sem o modelo de rede): a chave é o texto e o tom.
function renewKey(t) {
  if (!isToast(t) || t.querySelector(".ss-toast-timer, .ss-toast-undo, .ss-toast-undo-btn, .ss-toast-action") || t.hasAttribute("data-ss-net")) return null
  const tone = t.classList.contains("is-bad") ? "bad" : t.classList.contains("is-good") ? "good" : ""
  return `${tone}|${(t.querySelector(".ss-toast-msg")?.textContent || "").trim()}`
}

function duplicateOf(stack, key, except) {
  if (!key || !stacked(stack)) return null
  return live(stack).find((t) => t !== except && renewKey(t) === key) || null
}

function renew(t) {
  t.dataset.ssSeq = String(++seq)
  t.dispatchEvent(new CustomEvent("ss-toast:renew"))
  layoutStack(t.parentElement)
}

// Pilha aberta: mouse em cima, foco dentro ou toque; fecha ao sair (com folga para cruzar o vão entre avisos),
// desfocar ou tocar fora. Pausa e retoma todos (ss-toasts:pause / ss-toasts:resume, ouvidos por cada aviso).
const wired = new WeakSet()
function wireStack(stack) {
  if (!stacked(stack) || wired.has(stack)) return
  wired.add(stack)
  let timer
  const open = () => {
    clearTimeout(timer)
    if (stack.classList.contains("is-open") || !live(stack).length) return
    stack.classList.add("is-open")
    layoutStack(stack)
    stack.dispatchEvent(new CustomEvent("ss-toasts:pause"))
  }
  const close = () => {
    clearTimeout(timer)
    if (!stack.classList.contains("is-open")) return
    stack.classList.remove("is-open")
    layoutStack(stack)
    stack.dispatchEvent(new CustomEvent("ss-toasts:resume"))
  }
  const later = () => { clearTimeout(timer); timer = setTimeout(close, 250) }
  stack.addEventListener("pointerover", (e) => { if (e.pointerType === "mouse") open() })
  stack.addEventListener("pointerout", (e) => { if (e.pointerType === "mouse" && !stack.contains(e.relatedTarget)) later() })
  stack.addEventListener("focusin", open)
  stack.addEventListener("focusout", (e) => { if (!stack.contains(e.relatedTarget)) later() })
  stack.addEventListener("pointerdown", (e) => { if (e.pointerType !== "mouse") open() })
  const outside = (e) => {
    if (!stack.isConnected) return document.removeEventListener("pointerdown", outside, true)
    if (!stack.contains(e.target)) close()
  }
  document.addEventListener("pointerdown", outside, true)
}

// Turbo Stream "append" na pilha com um aviso repetido: renova o que está na tela em vez de inserir outro nó.
if (typeof document !== "undefined" && !window.__ssToastRenew) {
  window.__ssToastRenew = true
  document.addEventListener("turbo:before-stream-render", (e) => {
    const stream = e.target
    if (stream?.getAttribute?.("action") !== "append") return
    const stack = document.getElementById(stream.getAttribute("target") || "")
    if (!stacked(stack)) return
    const tpl = stream.querySelector("template")
    const nodes = [...(tpl?.content?.children || [])]
    if (nodes.length !== 1) return
    const dup = duplicateOf(stack, renewKey(nodes[0]))
    if (!dup) return
    e.detail.render = () => renew(dup)
  })
}

// v1.40.0: aviso da pilha por JS, com a marcação do Ss::ToastComponent (ícone pelo tom, texto, ×), para o erro de uma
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
  // v1.83.0: o mesmo texto e tom de um aviso sem ação na tela renova esse (não insere outro).
  const dup = duplicateOf(stack, `${tone === "good" || tone === "bad" ? tone : ""}|${String(message).trim()}`)
  if (dup) { renew(dup); return dup }
  const lang = (document.documentElement.lang || "pt").slice(0, 2).toLowerCase()
  const t = document.createElement("div")
  t.className = ["ss-toast", tone === "good" || tone === "bad" ? `is-${tone}` : null, sticky ? "is-paused" : null].filter(Boolean).join(" ")
  t.setAttribute("role", tone === "bad" ? "alert" : "status")
  t.style.setProperty("--ss-toast-d", `${duration}s`)
  t.dataset.controller = "ss-toast"
  t.dataset.ssToastDurationValue = String(duration * 1000)
  t.dataset.ssToastStickyValue = String(!!sticky)
  t.dataset.ssSeq = String(++seq)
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
    if (stacked(this.stack)) {
      // Repetido que chegou por outro caminho (fora do ssToast e do turbo_stream): renova o de antes e sai calado.
      const dup = duplicateOf(this.stack, renewKey(this.element), this.element)
      if (dup) {
        this.element.setAttribute("data-ss-leaving", "")
        this.element.remove()
        renew(dup)
        return
      }
      if (!this.element.dataset.ssSeq) this.element.dataset.ssSeq = String(++seq)
      wireStack(this.stack)
      this.onStackPause = () => this.pause()
      this.onStackResume = () => this.resume()
      this.onRenew = () => this.renew()
      this.stack.addEventListener("ss-toasts:pause", this.onStackPause)
      this.stack.addEventListener("ss-toasts:resume", this.onStackResume)
      this.element.addEventListener("ss-toast:renew", this.onRenew)
      enforceLimit(this.stack, this.element, this.application)
      layoutStack(this.stack)
    } else {
      lastTop.set(this.element, this.element.getBoundingClientRect().top)
      reflow(this.stack, this.element)
    }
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
    this.stack?.removeEventListener("ss-toasts:pause", this.onStackPause)
    this.stack?.removeEventListener("ss-toasts:resume", this.onStackResume)
    this.element.removeEventListener("ss-toast:renew", this.onRenew)
  }

  // v1.83.0: repetido na pilha: o tempo volta ao começo (o anel também) e ele vai para a frente.
  renew() {
    if (this.closing || this.stickyValue) return
    clearTimeout(this.timeout)
    clearInterval(this.tick)
    this.started = null
    this.left = this.durationValue
    this.resume()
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
    if (this.stickyValue || this.started || this.dragging || this.closing) return
    // Pilha aberta em lista: todos ficam pausados até ela fechar.
    if (this.stack?.classList.contains("is-open")) return this.pause()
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
    // Os que ficam já tomam o lugar enquanto este sai.
    this.element.setAttribute("data-ss-leaving", "")
    layoutStack(this.stack)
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
    if (stacked(stack)) layoutStack(stack)
    else reflow(stack)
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
    this.element.style.transform = `${this.place()} translateX(${x}px) rotate(${(x / w) * 4}deg)`
    this.element.style.opacity = String(Math.max(0.2, 1 - Math.abs(x) / (w * 1.1)))
  }

  // Lugar do aviso na pilha (--ss-ty/--ss-sc do layoutStack), para o arrasto e a volta partirem dele, e não de y=0.
  place() {
    const cs = getComputedStyle(this.element)
    const ty = cs.getPropertyValue("--ss-ty").trim() || "0px"
    const sc = cs.getPropertyValue("--ss-sc").trim() || "1"
    return `translateY(${ty}) scale(${sc})`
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
    const rest = this.place()
    const from = { transform: this.element.style.transform || rest, opacity: this.element.style.opacity || 1 }
    this.element.style.transform = ""
    this.element.style.opacity = ""
    if (Math.abs(this.dx) < 3) return this.resume()
    if (this.dx > w * 0.35 || v > 0.5 || this.dx < -w * 0.6 || v < -0.9) {
      // Peteleco: sai voando no sentido do gesto.
      const dir = this.dx + v * 100 < 0 ? -1 : 1
      this.closing = true
      clearTimeout(this.timeout)
      this.element.setAttribute("data-ss-leaving", "")
      layoutStack(this.stack)
      const a = this.element.animate([from, { transform: `${rest} translateX(${dir * (w + 80)}px) rotate(${dir * 6}deg)`, opacity: 0 }],
                                     { duration: 220, easing: "cubic-bezier(.2, .6, .4, 1)", fill: "forwards" })
      a.finished.then(() => this.remove(), () => this.remove())
    } else {
      // Não passou do limite: volta com mola.
      this.element.animate([from, { transform: rest, opacity: 1 }], { duration: 520, easing: spring() })
      this.resume()
    }
  }
}
