import { Controller } from "@hotwired/stimulus"

// Popover (Ss::PopoverComponent, Ss::WhatsNewComponent, Ss::NotificationBellComponent, Ss::HelpMenuComponent): sem CSS
// anchor positioning, posiciona o painel junto do botão ao abrir (abaixo; vira para cima se faltar espaço).
// v1.99.0: o painel nasce do centro do botão e volta para ele ao fechar (CSS, v09_feedback.css). Aqui só a origem:
// --ss-pop-ox/--ss-pop-oy, o centro do botão nas coordenadas do painel, nos dois modos (anchor e fixed) e também virado
// para cima. Antes de abrir vai uma estimativa (o painel ainda não tem caixa); ao abrir, a medida.
export default class extends Controller {
  static targets = ["trigger", "panel"]

  connect() {
    this.onBefore = (e) => { if (e.newState === "open") this.estimate() }
    if (this.hasPanelTarget) this.panelTarget.addEventListener("beforetoggle", this.onBefore)
  }

  disconnect() {
    if (this.hasPanelTarget) this.panelTarget.removeEventListener("beforetoggle", this.onBefore)
  }

  place(event) {
    if (event.newState !== "open") return
    const panel = this.panelTarget
    const r = this.triggerTarget.getBoundingClientRect()
    if (CSS.supports("anchor-name: --a")) return this.measure(r)
    const end = (panel.dataset.placement || "").endsWith("end")
    panel.style.position = "fixed"
    panel.style.margin = "0"
    const pw = panel.offsetWidth
    const ph = panel.offsetHeight
    // Como o anchor (position-area + flip-block): top-start abre em cima e só desce se faltar espaço; o resto, ao contrário.
    const cabeEmCima = r.top - ph - 8 > 8
    const cabeEmbaixo = r.bottom + 8 + ph <= innerHeight - 8
    const up = (panel.dataset.placement || "").startsWith("top") ? cabeEmCima || !cabeEmbaixo : !cabeEmbaixo && cabeEmCima
    const top = up ? r.top - ph - 8 : r.bottom + 8
    let left = end ? r.right - pw : r.left
    left = Math.max(8, Math.min(left, innerWidth - pw - 8))
    panel.style.top = `${top}px`
    panel.style.left = `${left}px`
    this.origin(r.left + r.width / 2 - left, r.top + r.height / 2 - top)
  }

  // Antes de abrir: o painel ainda sem caixa; a origem pelo lado do placement (começo, fim ou em cima).
  estimate() {
    const panel = this.panelTarget
    const r = this.triggerTarget.getBoundingClientRect()
    const placement = panel.dataset.placement || "bottom-start"
    const x = placement.endsWith("end") ? `calc(100% - ${r.width / 2}px)` : `${r.width / 2}px`
    const y = placement.startsWith("top") ? `calc(100% + ${8 + r.height / 2}px)` : `${-8 - r.height / 2}px`
    panel.style.setProperty("--ss-pop-ox", x)
    panel.style.setProperty("--ss-pop-oy", y)
  }

  // Aberto pelo CSS anchor (e talvez virado pelo position-try): a caixa já está escalada pela entrada; desfaz a escala
  // em volta da origem atual para achar o canto de verdade e põe a origem no centro do botão.
  measure(r) {
    const panel = this.panelTarget
    const box = panel.getBoundingClientRect()
    const w = panel.offsetWidth
    if (!w || !box.width) return
    const s = box.width / w
    const [ox, oy] = getComputedStyle(panel).transformOrigin.split(" ").map(parseFloat)
    const left = box.left - ox * (1 - s)
    const top = box.top - oy * (1 - s)
    this.origin(r.left + r.width / 2 - left, r.top + r.height / 2 - top)
  }

  origin(x, y) {
    this.panelTarget.style.setProperty("--ss-pop-ox", `${x}px`)
    this.panelTarget.style.setProperty("--ss-pop-oy", `${y}px`)
  }
}
