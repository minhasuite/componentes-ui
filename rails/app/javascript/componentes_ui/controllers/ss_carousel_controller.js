import { Controller } from "@hotwired/stimulus"
import { ssFormat } from "componentes_ui/controllers/ss_intl"

// Ss::SnapCarouselComponent (v1.9, par do SsSnapCarousel): scroll-snap no centro; a cada rolagem, --d (0..1, a
// distância do item ao meio em larguras de item) encolhe e apaga os vizinhos; o item do meio ganha data-current,
// as bolinhas/contador seguem e sai "ss-carousel:change" { index }. ← → andam um item.
// v1.91.0 · com .ss-carousel--depth publica também --dx (a distância com sinal, de -3 a 3: negativa à esquerda) e --z
// (o mais perto do meio por cima); data-far esconde quem passa de 2 itens e data-sharp tira o filtro do que está no
// meio. Sem a classe, nada disso é escrito.
// v1.111.0 · com select (data-ss-carousel-select-value, o select: true do componente) o rádio do slide do meio fica
// marcado (ao abrir e a cada troca do meio); o clique num slide que não é o do meio só o traz para o meio (sem marcar o
// rádio dele antes da hora), e o rádio de um vizinho marcado pelo teclado traz o slide dele para o meio. Sem select,
// nada muda.
const reduced = () => matchMedia("(prefers-reduced-motion: reduce)").matches

export default class extends Controller {
  static targets = ["track", "slide", "dots", "count", "prev", "next"]
  static values = { index: Number, of: String, select: Boolean }

  connect() {
    this.current = this.indexValue
    if (this.selectValue) this.check(this.current)
    requestAnimationFrame(() => { this.go(this.current, false); this.paint() })
  }

  disconnect() { cancelAnimationFrame(this.frame) }

  scrolled() {
    cancelAnimationFrame(this.frame)
    this.frame = requestAnimationFrame(() => this.paint())
  }

  paint() {
    const t = this.trackTarget
    const mid = t.scrollLeft + t.clientWidth / 2
    const depth = this.element.classList.contains("ss-carousel--depth")
    let best = 0, bestD = Infinity
    this.slideTargets.forEach((s, i) => {
      const c = s.offsetLeft + s.offsetWidth / 2
      const dx = (c - mid) / Math.max(1, s.offsetWidth)
      const d = Math.abs(dx)
      if (d < bestD) { bestD = d; best = i }
      s.style.setProperty("--d", Math.min(1, d).toFixed(3))
      if (depth) {
        s.style.setProperty("--dx", Math.max(-3, Math.min(3, dx)).toFixed(3))
        s.style.setProperty("--z", String(100 - Math.round(Math.min(d, 9) * 10)))
        s.toggleAttribute("data-far", d >= 2.5)
        s.toggleAttribute("data-sharp", d < 0.02)
      }
    })
    if (best !== this.current) {
      this.current = best
      if (this.selectValue) this.check(best)
      navigator.vibrate?.(4)
      this.dispatch("change", { detail: { index: best }, prefix: "ss-carousel" })
    }
    const n = this.slideTargets.length
    this.slideTargets.forEach((s, i) => s.toggleAttribute("data-current", i === best))
    if (this.hasDotsTarget) [...this.dotsTarget.children].forEach((d, i) => d.toggleAttribute("data-current", i === best))
    if (this.hasCountTarget) {
      const text = `${best + 1}/${n}`
      if (this.countTarget.textContent !== text) this.countTarget.textContent = text
      this.countTarget.setAttribute("aria-label", ssFormat(this.ofValue, { n: best + 1, total: n }))
    }
    if (this.hasPrevTarget) this.prevTarget.disabled = best === 0
    if (this.hasNextTarget) this.nextTarget.disabled = best === n - 1
  }

  go(i, smooth = true) {
    const s = this.slideTargets[Math.max(0, Math.min(this.slideTargets.length - 1, i))]
    if (!s) return
    const t = this.trackTarget
    const left = s.offsetLeft + s.offsetWidth / 2 - t.clientWidth / 2
    t.scrollTo({ left, behavior: smooth && !reduced() ? "smooth" : "auto" })
  }

  // v1.111.0 · select: marca o rádio do slide i (e avisa o formulário com "change").
  check(i) {
    const radio = this.slideTargets[i]?.querySelector('input[type="radio"]')
    if (!radio || radio.checked) return
    radio.checked = true
    radio.dispatchEvent(new Event("change", { bubbles: true }))
  }

  slideOf(el) { return this.slideTargets.findIndex((s) => s.contains(el)) }

  // Clique num slide que não é o do meio: só rola até ele (o rádio é marcado quando ele chega ao meio).
  pick(e) {
    if (!this.selectValue) return
    const i = this.slideOf(e.target)
    if (i < 0 || i === this.current) return
    e.preventDefault()
    this.go(i)
  }

  // Rádio de um vizinho marcado pelo teclado (setas do grupo): o slide dele vem para o meio.
  picked(e) {
    if (!this.selectValue || e.target.type !== "radio" || !e.target.checked) return
    const i = this.slideOf(e.target)
    if (i >= 0 && i !== this.current) this.go(i)
  }

  prev() { this.go(this.current - 1) }
  next() { this.go(this.current + 1) }

  key(e) {
    if (e.target !== this.trackTarget) return
    if (e.key === "ArrowLeft") { e.preventDefault(); this.prev() }
    if (e.key === "ArrowRight") { e.preventDefault(); this.next() }
  }
}
