import { Controller } from "@hotwired/stimulus"
import { inView } from "componentes_ui/controllers/ss_in_view_controller"

// Ss::ScrambleTextComponent (v1.89.0, par do SsScrambleText). A frase começa embaralhada e resolve letra a letra da
// esquerda para a direita: o 1º quarto do tempo é só embaralhado, depois uma letra por vez até a última no fim do
// duration. Letra resolvida não muda mais; espaço fica espaço; os caracteres aleatórios trocam a cada 60 ms e levam
// um dos tons .is-t0..t3 (marca e semânticas, no CSS). Com várias frases, depois da pausa embaralha a próxima.
// Começa quando entra na tela (inView). Reduzir movimento: frase direta e, com várias, troca direta na pausa.
// O .ss-sr leva a frase atual, sem aria-live: o leitor lê quando chega nela, sem anúncio a cada troca.
const reduced = () => matchMedia("(prefers-reduced-motion: reduce)").matches
export const GLYPHS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789#%&*@$!?<>/=+"
const STEP = 60 // ms entre as trocas do embaralhado
const HEAD = 0.25 // fração do tempo só embaralhada

export default class extends Controller {
  static targets = ["out", "sr"]
  static values = { phrases: Array, duration: { type: Number, default: 1200 }, pause: { type: Number, default: 2400 }, loop: Boolean }

  connect() {
    this.index = 0
    if (!this.phrasesValue.length) return
    this.stop = inView(this.element, { onEnter: () => this.play(0) })
  }

  disconnect() {
    this.stop?.()
    cancelAnimationFrame(this.frame)
    clearTimeout(this.timer)
    // Volta à frase atual: o cache do Turbo não guarda letra embaralhada.
    this.show(this.phrasesValue[this.index] ?? "")
  }

  get hasNext() {
    const n = this.phrasesValue.length
    return n > 1 && (this.loopValue || this.index < n - 1)
  }

  play(i) {
    // ss:replay pode chegar no meio da animação ou da pausa: um ciclo só por vez.
    cancelAnimationFrame(this.frame)
    clearTimeout(this.timer)
    this.index = i
    const phrase = this.phrasesValue[i]
    if (this.hasSrTarget) this.srTarget.textContent = phrase
    if (reduced() || this.durationValue <= 0) { this.show(phrase); return this.next() }
    const start = performance.now()
    let last = ""
    const tick = (now) => {
      const elapsed = now - start
      const p = Math.min(1, elapsed / this.durationValue)
      if (p >= 1) { this.show(phrase); return this.next() }
      const step = Math.floor(elapsed / STEP)
      const resolved = this.resolvedCount(phrase, p)
      const key = `${step}:${resolved}`
      if (key !== last) { last = key; this.paint(phrase, p, step) }
      this.frame = requestAnimationFrame(tick)
    }
    this.paint(phrase, 0, 0)
    this.frame = requestAnimationFrame(tick)
  }

  next() {
    if (!this.hasNext) return
    this.timer = setTimeout(() => this.play((this.index + 1) % this.phrasesValue.length), this.pauseValue)
  }

  resolvedCount(phrase, p) {
    const n = phrase.length
    let k = 0
    while (k < n && p >= HEAD + (1 - HEAD) * (k + 1) / n) k++
    return k
  }

  show(text) {
    if (this.hasOutTarget) this.outTarget.textContent = text
  }

  // Letras até o limite delas resolvidas; o resto, glifo aleatório num span com o tom.
  paint(phrase, p, step) {
    if (!this.hasOutTarget) return
    const out = this.outTarget
    const frag = document.createDocumentFragment()
    let plain = ""
    const flush = () => { if (plain) { frag.append(plain); plain = "" } }
    const n = phrase.length
    for (let k = 0; k < n; k++) {
      const ch = phrase[k]
      if (/\s/.test(ch) || p >= HEAD + (1 - HEAD) * (k + 1) / n) { plain += ch; continue }
      flush()
      const h = hash(k, step, this.index)
      const s = document.createElement("span")
      s.className = `ss-scramble-c is-t${Math.floor(h / 7) % 4}`
      s.textContent = GLYPHS[h % GLYPHS.length]
      frag.append(s)
    }
    flush()
    out.replaceChildren(frag)
  }
}

// Pseudoaleatório determinístico (mesmo quadro, mesmo glifo), como o do app.
function hash(k, step, phrase) {
  let x = Math.imul(k, 73856093) ^ Math.imul(step, 19349663) ^ Math.imul(phrase, 83492791)
  x = Math.imul(x ^ (x >>> 13), 1274126177)
  return (x ^ (x >>> 16)) & 0x7fffffff
}
