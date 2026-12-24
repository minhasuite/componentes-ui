import { Controller } from "@hotwired/stimulus"

// Ss::SwapComponent (v1.117.0, par do SsSwap), minhasuite/issues#409: troca o conteúdo do contêiner com um efeito do
// registro. el.ssSwap(conteudo) (Node, DocumentFragment ou HTML) põe um .ss-swap-pane novo na mesma célula da grade,
// anima quem sai e quem entra (Element.animate, tempo do token --ss-dur-*) e tira o de antes do DOM no fim (os
// controllers dele desconectam). Devolve uma Promise e dispara "ss-swap:done" no contêiner. Troca nova no meio de
// outra termina a de antes na hora. Durante a troca, o painel que sai fica inert e aria-hidden.
// O efeito é o data-ss-swap-effect-value (ou o 2º argumento); desconhecido = none. Reduzir movimento
// (prefers-reduced-motion ou .ss-reduce-motion no <html>) ou sem Element.animate = none.
//
// Registro aberto/fechado: efeito novo = registerSwapEffect(nome, { duration: "--ss-dur-long", enter: [...], leave:
// [...] }) com os keyframes de quem entra e de quem sai; nada de case por efeito aqui dentro.
const EFFECTS = new Map()

export function registerSwapEffect(name, def) { EFFECTS.set(String(name), def) }
export function swapEffect(name) { return EFFECTS.get(String(name)) || EFFECTS.get("none") }
export function swapEffects() { return [...EFFECTS.keys()] }

registerSwapEffect("none", { duration: null, enter: null, leave: null })
registerSwapEffect("fade", { duration: "--ss-dur-medium", enter: [{ opacity: 0 }, { opacity: 1 }], leave: [{ opacity: 1 }, { opacity: 0 }] })
registerSwapEffect("slide", {
  duration: "--ss-dur-long",
  enter: [{ transform: "translateX(100%)" }, { transform: "translateX(0)" }],
  leave: [{ transform: "translateX(0)" }, { transform: "translateX(-100%)" }]
})
registerSwapEffect("zoom", {
  duration: "--ss-dur-long",
  enter: [{ opacity: 0, transform: "scale(.92)" }, { opacity: 1, transform: "scale(1)" }],
  leave: [{ opacity: 1, transform: "scale(1)" }, { opacity: 0, transform: "scale(1.08)" }]
})

const reduced = () => document.documentElement.classList.contains("ss-reduce-motion") || matchMedia("(prefers-reduced-motion: reduce)").matches

// "280ms" / ".4s" do token → ms.
function ms(el, token) {
  const v = getComputedStyle(el).getPropertyValue(token).trim()
  if (!v) return 0
  return v.endsWith("ms") ? parseFloat(v) : parseFloat(v) * 1000
}

// A curva do token (--ss-ease-enter/-exit), com a do navegador de reserva.
const ease = (el, token, fallback) => getComputedStyle(el).getPropertyValue(token).trim() || fallback

export default class extends Controller {
  static targets = ["pane"]
  static values = { effect: { type: String, default: "fade" } }

  connect() {
    this.element.ssSwap = (content, effect) => this.swap(content, effect)
  }

  disconnect() {
    this.finish()
    delete this.element.ssSwap
  }

  swap(content, effect = this.effectValue) {
    this.finish()
    const old = this.paneTargets.at(-1)
    const pane = document.createElement("div")
    pane.className = "ss-swap-pane"
    pane.setAttribute("data-ss-swap-target", "pane")
    if (typeof content === "string") pane.innerHTML = content
    else if (content) pane.append(content)
    const def = swapEffect(effect)
    const dur = def.duration && !reduced() && typeof pane.animate === "function" ? ms(this.element, def.duration) : 0
    if (!old || !dur) {
      this.element.querySelectorAll(":scope > .ss-swap-pane").forEach((p) => p.remove())
      this.element.append(pane)
      return this.done(pane)
    }
    old.inert = true
    old.setAttribute("aria-hidden", "true")
    this.element.classList.add("is-swapping")
    this.element.append(pane)
    const opts = { duration: dur, fill: "both" }
    const out = old.animate(def.leave, { ...opts, easing: ease(this.element, "--ss-ease-exit", "ease-in") })
    const inn = pane.animate(def.enter, { ...opts, easing: ease(this.element, "--ss-ease-enter", "ease-out") })
    this.running = { old, out, inn }
    return Promise.all([out.finished, inn.finished]).catch(() => {}).then(() => {
      if (this.running?.inn !== inn) return pane
      this.finish()
      return this.done(pane)
    })
  }

  // Termina a troca em curso na hora: o de antes sai e o novo fica sem estilo de animação.
  finish() {
    const r = this.running
    if (!r) return
    this.running = null
    r.out.cancel()
    r.inn.cancel()
    r.old.remove()
    this.element.classList.remove("is-swapping")
  }

  done(pane) {
    this.element.dispatchEvent(new CustomEvent("ss-swap:done", { bubbles: true, detail: { pane } }))
    return Promise.resolve(pane)
  }
}
