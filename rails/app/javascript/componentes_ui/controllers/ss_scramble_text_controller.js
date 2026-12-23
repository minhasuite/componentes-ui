import { Controller } from "@hotwired/stimulus"
import { inView } from "componentes_ui/controllers/ss_in_view_controller"

// Ss::ScrambleTextComponent (v1.89.0, par do SsScrambleText). A frase começa embaralhada e resolve letra a letra da
// esquerda para a direita: o 1º quarto do tempo é só embaralhado, depois uma letra por vez até a última no fim do
// duration. Letra resolvida não muda mais; espaço fica espaço; os caracteres aleatórios trocam a cada 60 ms e levam
// um dos tons .is-t0..t3 (marca e semânticas, no CSS). Com várias frases, depois da pausa embaralha a próxima.
// Começa quando entra na tela (inView). Reduzir movimento: frase direta e, com várias, troca direta na pausa.
// O .ss-sr leva a frase atual, sem aria-live: o leitor lê quando chega nela, sem anúncio a cada troca.
// v1.103.0: mono false (.ss-scramble--inherit, fonte do pai): o texto final fica intacto no fluxo, só transparente
// (.is-scrambling: a cópia invisível que dá largura, altura, quebras e kerning), e uma camada fora do fluxo
// (.ss-scramble-layer) desenha cada letra, resolvida ou sorteada, na caixa dela, medida uma vez com Range: nada dentro
// do texto muda, então nada pula, nem por arredondamento. v1.112.2: a medida vale enquanto as linhas do texto final
// (getClientRects) forem as mesmas; a fonte web que chega no meio (a 1ª visita abre na fonte de reserva, mais larga, que
// quebrava "Crie a sua senha" em duas linhas) ou a janela que muda de largura medem de novo no quadro seguinte.
// once: enviar um formulário da página marca a frase no sessionStorage, e a renderização seguinte (ex.: o 422 do login
// com erro) mostra pronto, sem tocar de novo.
const reduced = () => matchMedia("(prefers-reduced-motion: reduce)").matches
export const GLYPHS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789#%&*@$!?<>/=+"
const STEP = 60 // ms entre as trocas do embaralhado
const HEAD = 0.25 // fração do tempo só embaralhada
const ONCE_KEY = "ss-scramble-text:submitted"
const ONCE_MS = 30000 // o envio só vale para a renderização logo em seguida

export default class extends Controller {
  static targets = ["out", "sr"]
  static values = { phrases: Array, duration: { type: Number, default: 1200 }, pause: { type: Number, default: 2400 }, loop: Boolean,
                    mono: { type: Boolean, default: true }, once: Boolean }

  connect() {
    this.index = 0
    if (!this.phrasesValue.length) return
    if (this.onceValue) {
      const skip = this.submittedHere()
      this.onSubmit = () => this.markSubmitted()
      document.addEventListener("submit", this.onSubmit, true)
      if (skip) return
    }
    this.stop = inView(this.element, { onEnter: () => this.play(0) })
  }

  // A frase acabou de tocar e a página voltou de um envio (senha errada): fica pronta. A marca vale uma vez.
  submittedHere() {
    try {
      const raw = sessionStorage.getItem(ONCE_KEY)
      if (!raw) return false
      sessionStorage.removeItem(ONCE_KEY)
      const { text, at } = JSON.parse(raw)
      return text === this.phrasesValue[0] && Date.now() - at < ONCE_MS
    } catch { return false }
  }

  markSubmitted() {
    try { sessionStorage.setItem(ONCE_KEY, JSON.stringify({ text: this.phrasesValue[0], at: Date.now() })) } catch { /* sem storage: toca de novo */ }
  }

  disconnect() {
    if (this.onSubmit) document.removeEventListener("submit", this.onSubmit, true)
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
    // A camada (mono false) foi medida para a frase anterior: mede de novo para esta.
    this.layer?.remove()
    this.layer = this.boxes = this.lines = null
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
    this.layer?.remove()
    this.layer = this.boxes = this.lines = null
    this.element.classList.remove("is-scrambling")
    if (this.hasOutTarget) this.outTarget.textContent = text
  }

  // Letras até o limite delas resolvidas; o resto, glifo aleatório num span com o tom.
  paint(phrase, p, step) {
    if (!this.hasOutTarget) return
    if (!this.monoValue) return this.paintLayer(phrase, p, step)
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

  // Fonte herdada: o texto final fica no fluxo, transparente, e a camada desenha cada letra (a resolvida na cor do
  // texto, a embaralhada com o glifo e o tom) centrada na caixa dela. As caixas são medidas no 1º quadro e de novo
  // quando as linhas do texto final mudam, com a origem na própria camada: vale em h1, h2 ou span, numa linha ou em várias.
  paintLayer(phrase, p, step) {
    if (!this.layer) {
      this.outTarget.textContent = phrase
      this.element.classList.add("is-scrambling")
      this.layer = document.createElement("span")
      this.layer.className = "ss-scramble-layer"
      this.layer.setAttribute("aria-hidden", "true")
      this.element.append(this.layer)
    }
    // As linhas do texto final, relativas à camada: mudaram (fonte que chegou, outra largura), mede de novo.
    const o = this.layer.getBoundingClientRect()
    const lines = Array.prototype.map.call(this.outTarget.getClientRects(),
      (r) => `${Math.round(r.left - o.left)},${Math.round(r.top - o.top)},${Math.round(r.width)},${Math.round(r.height)}`).join(";")
    if (lines !== this.lines) {
      this.lines = lines
      const node = this.outTarget.firstChild
      const range = document.createRange()
      this.boxes = Array.prototype.map.call(phrase, (ch, k) => {
        if (/\s/.test(ch) || !node) return null
        range.setStart(node, k)
        range.setEnd(node, k + 1)
        const r = range.getBoundingClientRect()
        return `left:${r.left - o.left}px;top:${r.top - o.top}px;width:${r.width}px;height:${r.height}px;line-height:${r.height}px`
      })
    }
    const frag = document.createDocumentFragment()
    const n = phrase.length
    for (let k = 0; k < n; k++) {
      const box = this.boxes[k]
      if (!box) continue
      const g = document.createElement("span")
      g.style.cssText = box
      if (p >= HEAD + (1 - HEAD) * (k + 1) / n) {
        g.className = "ss-scramble-g"
        g.textContent = phrase[k]
      } else {
        const h = hash(k, step, this.index)
        g.className = `ss-scramble-g is-t${Math.floor(h / 7) % 4}`
        g.textContent = GLYPHS[h % GLYPHS.length]
      }
      frag.append(g)
    }
    this.layer.replaceChildren(frag)
  }
}

// Pseudoaleatório determinístico (mesmo quadro, mesmo glifo), como o do app.
function hash(k, step, phrase) {
  let x = Math.imul(k, 73856093) ^ Math.imul(step, 19349663) ^ Math.imul(phrase, 83492791)
  x = Math.imul(x ^ (x >>> 13), 1274126177)
  return (x ^ (x >>> 16)) & 0x7fffffff
}
