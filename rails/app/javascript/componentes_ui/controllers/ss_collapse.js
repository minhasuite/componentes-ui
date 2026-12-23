import { reduced } from "componentes_ui/controllers/ss_motion_controller"

// v1.94.0 · encolher e abrir um item de lista no lugar, com os vizinhos subindo ou descendo junto. Usado pelo
// ss-undoable (remover com desfazer) e pelo ss-animated-list (item que entra ou sai por Turbo Stream).
//
//   shrink(el)  o item encolhe até zero (altura, margem, padding, borda, opacidade e escala .94) e fica assim
//               (fill: forwards) até sair do DOM ou o reverse() trazer de volta;
//   grow(el)    o item que acabou de entrar abre do zero ao tamanho; no fim não sobra estilo inline nenhum (nem
//               style="" vazio, v1.113.0).
//
// Os dois devolvem um Motion ({ finished, reverse(easing), cancel() }) ou null quando não há o que animar
// (motionOff(), ou o navegador sem Element.animate): aí quem chamou mostra ou some na hora.
//
// Linha de tabela (<tr>): a altura do tr não encolhe (a célula cresce até o conteúdo). O conteúdo de cada célula
// vai, só durante a animação, para uma <div data-ss-collapse> com overflow: hidden, que encolhe; a célula anima
// padding-block e borda. No grow a div sai no fim e o conteúdo volta para a célula (os controllers de dentro
// reconectam uma vez). Pai com gap (grid, flex em coluna): o vão do item não anima (a trilha da grade não fica
// negativa), então o vizinho de baixo anima margin-top até −gap (no último item, o de cima anima margin-bottom),
// para o vão fechar junto; quando o item sai do DOM, essa margem sai no mesmo quadro e nada salta.
//
// Duração e curva: --ss-dur-medium com --ss-ease-exit (encolher) ou --ss-ease-enter (abrir), lidos do elemento.

// Reduzir movimento: o do sistema (prefers-reduced-motion) ou o ajuste da página (.ss-reduce-motion no <html>).
export const motionOff = () => reduced() || document.documentElement.classList.contains("ss-reduce-motion")

export function duration(el, name = "--ss-dur-medium", fallback = 280) {
  const v = getComputedStyle(el).getPropertyValue(name).trim()
  const n = parseFloat(v)
  return Number.isFinite(n) ? (v.endsWith("ms") ? n : n * 1000) : fallback
}

export function easing(el, name, fallback) {
  const v = getComputedStyle(el).getPropertyValue(name).trim()
  return v && CSS.supports("transition-timing-function", v) ? v : fallback
}

// O vão entre os itens que o pai põe sozinho (gap), só quando os itens vão um embaixo do outro.
function rowGap(el) {
  const p = el.parentElement
  if (!p) return 0
  const cs = getComputedStyle(p)
  const coluna = cs.display.includes("grid") || (cs.display.includes("flex") && cs.flexDirection.startsWith("column"))
  const g = parseFloat(cs.rowGap)
  return coluna && Number.isFinite(g) ? g : 0
}

// O vizinho que fecha o vão do gap: o primeiro irmão à vista que não está saindo.
function neighbor(el, dir) {
  for (let n = el[dir]; n; n = n[dir]) {
    if (!n.hidden && !n.classList.contains("is-removing") && getComputedStyle(n).display !== "none") return n
  }
  return null
}

// Guarda o style inline das propriedades mexidas, para devolver igualzinho no fim.
function keep(el, props) {
  const before = props.map((p) => [p, el.style.getPropertyValue(p), el.style.getPropertyPriority(p)])
  return () => before.forEach(([p, v, prio]) => (v ? el.style.setProperty(p, v, prio) : el.style.removeProperty(p)))
}

function block(el) {
  const cs = getComputedStyle(el)
  return {
    full: { height: `${el.getBoundingClientRect().height}px`, opacity: 1, transform: "scale(1)",
            marginTop: cs.marginTop, marginBottom: cs.marginBottom, paddingTop: cs.paddingTop, paddingBottom: cs.paddingBottom,
            borderTopWidth: cs.borderTopWidth, borderBottomWidth: cs.borderBottomWidth },
    gone: { height: "0px", opacity: 0, transform: "scale(.94)", marginTop: "0px", marginBottom: "0px",
            paddingTop: "0px", paddingBottom: "0px", borderTopWidth: "0px", borderBottomWidth: "0px" },
  }
}

// Monta as animações (sem tocar ainda) e a limpeza. `from`/`to` são "full" ou "gone".
function build(el, from, to, timing) {
  const anims = []
  const undo = []
  if (el.tagName === "TR") {
    for (const cell of el.cells) {
      const ccs = getComputedStyle(cell)
      const box = document.createElement("div")
      box.dataset.ssCollapse = ""
      box.style.overflow = "hidden"
      box.append(...cell.childNodes)
      cell.append(box)
      const h = `${box.getBoundingClientRect().height}px`
      undo.push(() => { if (box.parentNode === cell) { cell.append(...box.childNodes); box.remove() } })
      const c = { full: { paddingTop: ccs.paddingTop, paddingBottom: ccs.paddingBottom, borderTopWidth: ccs.borderTopWidth, borderBottomWidth: ccs.borderBottomWidth },
                  gone: { paddingTop: "0px", paddingBottom: "0px", borderTopWidth: "0px", borderBottomWidth: "0px" } }
      const b = { full: { height: h, opacity: 1 }, gone: { height: "0px", opacity: 0 } }
      anims.push(cell.animate([c[from], c[to]], timing), box.animate([b[from], b[to]], timing))
    }
  } else {
    const g = rowGap(el)
    const next = g && neighbor(el, "nextElementSibling")
    const n = next || (g && neighbor(el, "previousElementSibling"))
    if (n) {
      const prop = next ? "marginTop" : "marginBottom"
      const base = parseFloat(getComputedStyle(n)[prop]) || 0
      const k = { full: { [prop]: `${base}px` }, gone: { [prop]: `${base - g}px` } }
      anims.push(n.animate([k[from], k[to]], timing))
    }
    const k = block(el)
    // Por último (o undo roda de trás para frente): o style que ficou vazio sai inteiro (v1.113.0).
    undo.push(() => { if (el.getAttribute("style") === "") el.removeAttribute("style") })
    undo.push(keep(el, ["overflow", "box-sizing"]))
    el.style.overflow = "hidden"
    el.style.boxSizing = "border-box"
    anims.push(el.animate([k[from], k[to]], timing))
  }
  return { anims, cleanup: () => { anims.forEach((a) => a.cancel()); undo.reverse().forEach((f) => f()) } }
}

class Motion {
  constructor(el, { anims, cleanup }) {
    this.el = el
    this.anims = anims
    this.cleanup = cleanup
  }

  get finished() { return Promise.all(this.anims.map((a) => a.finished)) }

  // Volta ao tamanho cheio pelo mesmo caminho (o Desfazer) e limpa tudo no fim.
  reverse(ease = easing(this.el, "--ss-ease-enter", "ease-out")) {
    this.anims.forEach((a) => { a.effect.updateTiming({ easing: ease }); a.reverse() })
    const done = () => this.cancel()
    return this.finished.then(done, done)
  }

  // Para e tira tudo (animações, a div das células, os estilos inline).
  cancel() {
    this.observer?.disconnect()
    if (!this.cleanup) return
    const c = this.cleanup
    this.cleanup = null
    c()
  }
}

const canAnimate = (el) => !motionOff() && typeof el.animate === "function"

export function shrink(el) {
  if (!canAnimate(el)) return null
  const timing = { duration: duration(el), easing: easing(el, "--ss-ease-exit", "ease-in"), fill: "forwards" }
  const m = new Motion(el, build(el, "full", "gone", timing))
  // Saiu do DOM (o remove do Turbo, o commit do ss-undoable): a margem do vizinho sai antes do próximo quadro.
  const parent = el.parentNode
  if (parent) {
    const mo = new MutationObserver(() => { if (!el.isConnected || !m.cleanup) { mo.disconnect(); m.cancel() } })
    mo.observe(parent, { childList: true })
    m.observer = mo
  }
  return m
}

export function grow(el) {
  if (!canAnimate(el)) return null
  const timing = { duration: duration(el), easing: easing(el, "--ss-ease-enter", "ease-out"), fill: "backwards" }
  const m = new Motion(el, build(el, "gone", "full", timing))
  const done = () => m.cancel()
  m.finished.then(done, done)
  return m
}
