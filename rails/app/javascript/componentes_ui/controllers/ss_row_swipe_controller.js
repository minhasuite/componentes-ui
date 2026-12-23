import { Controller } from "@hotwired/stimulus"

// v1.85.0 · Ss::RowActionsComponent(swipe: true), par do SsSwipeAction(endActions:) do app. Só no toque
// ((hover: none) ou (pointer: coarse)); com o mouse não faz nada e vale o hover de sempre. A linha (li, .ss-item,
// .ss-row, .ss-card ou [data-ss-row] mais próximo; dentro de tr, só na tabela em cartão: v1.104.0) ganha data-ss-swipe-row e --ss-swipe-n (nº
// de botões); o CSS (v1850_row_swipe_web.css) põe as ações atrás da linha. Arrastar para a esquerda desloca a linha
// (--ss-swipe-x) e revela os botões; soltar da metade da largura aberta em diante deixa aberta (.is-open), antes
// volta. Passar da largura aberta é elástico e nunca dispara ação. Tocar fora, tocar na linha aberta (o toque não
// chega à linha), rolar a página ou abrir outra linha fecha: uma aberta por página. Arraste vertical rola a página
// (touch-action: pan-y). Reduzir movimento: abre e fecha direto (.is-instant, sem transição).
// v1.104.0 · Ss::DataTableComponent#actions(swipe: true): dentro de tr liga só com a tabela em cartão (.ss-dt sem
// .is-scroll, abaixo de 640 px, a regra do v09_dados.css) e no toque; na tabela larga fica como sem o gesto. A linha
// é o tr. Os botões contados (e mostrados) são os filhos sem .ss-row-swipe-hide (o .ss-row-swipe-only só aparece aqui).
// v1.109.0 · sem nenhum botão contado (count 0: a linha que não tem ação, como o título pago que o vendedor vê), o gesto
// não liga: a linha não ganha data-ss-swipe-row e o toque a abre como sem o gesto (antes arrastava no elástico, abria
// vazia e engolia o próximo toque). Vale para o tr e para a lista.
const TOUCH = "(hover: none), (pointer: coarse)"
const REDUCE = "(prefers-reduced-motion: reduce)"
const ROW = "li, .ss-item, .ss-row, .ss-card, [data-ss-row]"
const CARD = "(max-width: 639px)"
const BTN_REM = 5 // --ss-swipe-btn: 5rem, a largura de cada botão (80 px, igual ao SsSwipeAction.actionWidth)
const SLOP = 8

let openOne = null

// Igual ao SsSwipeAction.rubber do Flutter: igual até o limite, depois cresce cada vez menos (no máximo +25% da
// largura da linha).
export function ssSwipeRubber(raw, limit, width) {
  const a = Math.abs(raw)
  if (a <= limit) return raw
  const over = a - limit
  const cap = width * 0.25
  return Math.sign(raw) * (limit + (over * cap) / (over + cap))
}

export default class extends Controller {
  connect() {
    const tr = this.element.closest("tr")
    if (tr) {
      // Só na tabela que vira cartão no celular (stack: false rola de lado e fica sem o gesto).
      const dt = tr.closest(".ss-dt")
      if (!dt || dt.classList.contains("is-scroll")) return
      this.row = tr
      this.card = window.matchMedia(CARD)
    } else {
      this.row = this.element.parentElement?.closest(ROW)
    }
    if (!this.row) return
    this.touch = window.matchMedia(TOUCH)
    this.sync = () => (this.touch.matches && (!this.card || this.card.matches) && this.count > 0 ? this.enable() : this.disable())
    this.touch.addEventListener("change", this.sync)
    this.card?.addEventListener("change", this.sync)
    this.sync()
  }

  disconnect() {
    this.touch?.removeEventListener("change", this.sync)
    this.card?.removeEventListener("change", this.sync)
    this.disable()
  }

  // Botões do gesto: os filhos sem .ss-row-swipe-hide.
  get count() {
    return [...this.element.children].filter((c) => !c.classList.contains("ss-row-swipe-hide")).length
  }

  get openWidth() {
    const rem = parseFloat(getComputedStyle(document.documentElement).fontSize) || 16
    return this.count * BTN_REM * rem
  }

  get isOpen() { return this.row?.classList.contains("is-open") }

  enable() {
    if (this.on) return
    this.on = true
    this.row.setAttribute("data-ss-swipe-row", "")
    this.row.style.setProperty("--ss-swipe-n", String(this.count))
    this.down = (e) => this.onDown(e)
    this.move = (e) => this.onMove(e)
    this.up = (e) => this.onUp(e)
    this.click = (e) => this.onClick(e)
    this.outside = (e) => { if (this.isOpen && !this.row.contains(e.target)) this.close() }
    this.scroll = () => { if (this.isOpen && !this.drag) this.close() }
    this.row.addEventListener("pointerdown", this.down)
    this.row.addEventListener("pointermove", this.move)
    this.row.addEventListener("pointerup", this.up)
    this.row.addEventListener("pointercancel", this.up)
    this.row.addEventListener("click", this.click, true)
    document.addEventListener("pointerdown", this.outside, true)
    window.addEventListener("scroll", this.scroll, { capture: true, passive: true })
  }

  disable() {
    if (!this.on) return
    this.on = false
    this.close()
    this.row.removeAttribute("data-ss-swipe-row")
    this.row.style.removeProperty("--ss-swipe-n")
    this.row.removeEventListener("pointerdown", this.down)
    this.row.removeEventListener("pointermove", this.move)
    this.row.removeEventListener("pointerup", this.up)
    this.row.removeEventListener("pointercancel", this.up)
    this.row.removeEventListener("click", this.click, true)
    document.removeEventListener("pointerdown", this.outside, true)
    window.removeEventListener("scroll", this.scroll, { capture: true })
  }

  onDown(e) {
    if (e.pointerType === "mouse" || e.button > 0) return
    // Abrir (ou só tocar) outra linha fecha a aberta.
    if (openOne && openOne !== this) openOne.close()
    const onButton = this.element.contains(e.target)
    // Linha aberta: o toque nela (fora dos botões) só fecha.
    this.swallow = this.isOpen && !onButton
    this.start = { x: e.clientX, y: e.clientY, id: e.pointerId, base: this.isOpen ? -this.openWidth : 0 }
    this.drag = false
    this.dragged = false
  }

  onMove(e) {
    const s = this.start
    if (!s || e.pointerId !== s.id) return
    const dx = e.clientX - s.x
    const dy = e.clientY - s.y
    if (!this.drag) {
      if (Math.abs(dy) > SLOP && Math.abs(dy) >= Math.abs(dx)) { this.start = null; return } // rolagem
      if (Math.abs(dx) <= SLOP) return
      this.drag = true
      this.dragged = true
      this.row.classList.add("is-dragging")
      this.row.setPointerCapture?.(e.pointerId)
    }
    const raw = Math.min(0, s.base + dx)
    this.raw = raw
    const x = ssSwipeRubber(raw, this.openWidth, this.row.getBoundingClientRect().width)
    this.row.style.setProperty("--ss-swipe-x", `${x}px`)
    // Como no app: o rótulo só aparece quando o botão já tem largura para ele (nada de texto cortado no meio).
    this.row.classList.toggle("is-narrow", -x < this.openWidth * 0.75)
  }

  onUp(e) {
    const s = this.start
    this.start = null
    if (!s || e.pointerId !== s.id || !this.drag) return
    this.drag = false
    this.row.classList.remove("is-dragging")
    this.row.releasePointerCapture?.(e.pointerId)
    if (e.type !== "pointercancel" && -this.raw >= this.openWidth / 2) this.open()
    else this.close()
  }

  // Depois de arrastar, ou tocando na linha aberta, o clique não chega ao link/botão da linha.
  onClick(e) {
    if (this.dragged || this.swallow) {
      e.preventDefault()
      e.stopPropagation()
      if (this.swallow && !this.dragged) this.close()
      this.dragged = false
      this.swallow = false
      return
    }
    // v1.104.0 (como no app): o toque num botão da linha aberta aciona e fecha a linha, depois da ação (o submit ou
    // a visita saem antes). O botão do menu (popovertarget) e o que está dentro do balão não fecham.
    const btn = e.target.closest?.("a, button, input[type=submit]")
    if (this.isOpen && btn && this.element.contains(btn) && !btn.matches("[popovertarget]") && !btn.closest("[popover]")) {
      setTimeout(() => this.close(), 0)
    }
  }

  instant() {
    const reduce = window.matchMedia(REDUCE).matches
    this.row.classList.toggle("is-instant", reduce)
    return reduce
  }

  open() {
    if (!this.row) return
    if (openOne && openOne !== this) openOne.close()
    openOne = this
    this.instant()
    this.row.classList.add("is-open")
    this.row.classList.remove("is-narrow")
    this.row.style.removeProperty("--ss-swipe-x")
    this.element.dispatchEvent(new CustomEvent("ss-row-swipe:toggle", { bubbles: true, detail: { open: true } }))
  }

  close() {
    if (!this.row) return
    if (openOne === this) openOne = null
    const was = this.isOpen || this.row.style.getPropertyValue("--ss-swipe-x")
    this.instant()
    this.row.classList.remove("is-open", "is-dragging")
    // Fechando, os botões encolhem sem o rótulo.
    if (was) this.row.classList.add("is-narrow")
    this.row.style.removeProperty("--ss-swipe-x")
    // O foco num botão (Tab) mantém a linha aberta pelo CSS: tira o foco ao fechar.
    if (this.element.contains(document.activeElement)) document.activeElement.blur()
    if (was) this.element.dispatchEvent(new CustomEvent("ss-row-swipe:toggle", { bubbles: true, detail: { open: false } }))
  }
}
