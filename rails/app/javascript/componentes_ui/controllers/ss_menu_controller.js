import { Controller } from "@hotwired/stimulus"

// Menu de details/summary (Ss::MenuButtonComponent, v1.17): o navegador abre (Enter, Espaço ou clique no summary);
// aqui ele fecha. Esc fecha e devolve o foco ao gatilho; clique fora, Tab para fora e escolher um item fecham. Antes do
// cache do Turbo, fecha (a página guardada não volta com o menu aberto). Aberto, a lista fica dentro da tela.
// v1.98.0: a lista nasce do centro do gatilho e volta para ele ao fechar (CSS, v1980_menu_nasce_web.css); aqui só a
// origem exata (--ss-menu-ox/--ss-menu-oy), medida depois do deslocamento. Fechar é só tirar o [open]: a saída animada é
// do CSS, sem esperar animationend (nada fica aberto nem fecha duas vezes). No cache do Turbo a cópia guardada sai já
// fechada, sem a saída.
export default class extends Controller {
  static targets = ["trigger", "panel"]

  connect() {
    this.onClick = (e) => { if (!this.element.contains(e.target)) this.close() }
    this.onKey = (e) => {
      if (e.key !== "Escape" || !this.element.open) return
      e.preventDefault()
      this.close({ focus: true })
    }
    this.onCache = () => this.close()
    this.onResize = () => this.fit()
    document.addEventListener("click", this.onClick)
    document.addEventListener("keydown", this.onKey)
    document.addEventListener("turbo:before-cache", this.onCache)
    addEventListener("resize", this.onResize)
  }

  disconnect() {
    document.removeEventListener("click", this.onClick)
    document.removeEventListener("keydown", this.onKey)
    document.removeEventListener("turbo:before-cache", this.onCache)
    removeEventListener("resize", this.onResize)
  }

  toggled() { this.fit() }

  // Escolheu um item: fecha (o link segue).
  chosen(e) { if (e.target.closest("a, button")) this.close() }

  // Foco saiu do menu (Tab): fecha.
  left(e) { if (e.relatedTarget && !this.element.contains(e.relatedTarget)) this.close() }

  close({ focus = false } = {}) {
    if (!this.element.open) return
    this.element.open = false
    if (focus) this.triggerTarget.focus()
  }

  // Não cabe na largura da tela (8 px de respiro): alinha pela outra ponta do gatilho; se ainda não couber, encosta na borda.
  fit() {
    if (!this.element.open) return
    const panel = this.panelTarget
    const box = this.element.getBoundingClientRect()
    const width = panel.offsetWidth
    const left = box.left + panel.offsetLeft
    const max = document.documentElement.clientWidth - 8 - width
    const x = [left, box.left, box.right - width].find((v) => v >= 8 && v <= max) ?? Math.max(8, Math.min(left, max))
    panel.style.setProperty("--ss-menu-dx", `${x - left}px`)
    // A origem da escala: o centro do gatilho, relativo ao canto do painel já deslocado (layout, sem a escala).
    const t = this.triggerTarget.getBoundingClientRect()
    panel.style.setProperty("--ss-menu-ox", `${t.left + t.width / 2 - x}px`)
    panel.style.setProperty("--ss-menu-oy", `${t.top + t.height / 2 - (box.top + panel.offsetTop)}px`)
  }
}
