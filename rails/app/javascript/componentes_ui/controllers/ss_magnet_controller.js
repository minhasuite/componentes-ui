import { Controller } from "@hotwired/stimulus"

// O ímã (v1.93.0, minhasuite/issues#346; par do SsMagnetic e do SsButton(magnetic: true)): com o mouse sobre o
// elemento, ele é puxado de leve para o cursor, até 6 px em cada eixo, proporcional à distância do centro; ao sair,
// volta ao centro com uma transição curta. Só move pelas variáveis --ss-magnet-x/--ss-magnet-y (o CSS da v1.93.0
// aplica no translate): layout, tamanho e área de clique não mudam. Onde usar: site e o botão principal da tela de
// entrada. Onde não usar: telas de trabalho, listas, formulários, botão de largura toda.
//   <a class="ss-btn ss-btn-primary" data-controller="ss-magnet" href="/entrar">Começar →</a>
//   render Ss::ButtonComponent.new(label: "Começar", trailing_icon: "arrow-right", href: "/entrar", magnet: true)
// Parado: no toque e na caneta (só pointerType === "mouse" com (hover: hover) and (pointer: fine)), com
// prefers-reduced-motion: reduce ou .ss-reduce-motion no <html> (conferidos a cada movimento), e com o elemento
// desabilitado ([disabled], aria-disabled="true") ou ocupado (aria-busy="true"). Não há pointerdown nem toque:
// o clique segue igual, sem preventDefault nem atraso. Foco pelo teclado não move.
const MAX = 6
const PROPS = ["--ss-magnet-x", "--ss-magnet-y"]
const clamp = (v) => Math.min(Math.max(v, -1), 1)

export default class extends Controller {
  connect() {
    this.x = 0
    this.y = 0
    this.fine = matchMedia("(hover: hover) and (pointer: fine)")
    this.reduce = matchMedia("(prefers-reduced-motion: reduce)")
    this.move = (e) => {
      if (e.pointerType !== "mouse" || !this.fine.matches || this.stopped()) return this.reset()
      const r = this.element.getBoundingClientRect()
      if (!r.width || !r.height) return
      // O retângulo já vem deslocado pelo ímã: tira o deslocamento atual para medir do centro de verdade.
      const cx = r.left - this.x + r.width / 2
      const cy = r.top - this.y + r.height / 2
      this.x = clamp((e.clientX - cx) / (r.width / 2)) * MAX
      this.y = clamp((e.clientY - cy) / (r.height / 2)) * MAX
      this.element.classList.add("is-magnet")
      this.element.style.setProperty("--ss-magnet-x", `${this.x.toFixed(2)}px`)
      this.element.style.setProperty("--ss-magnet-y", `${this.y.toFixed(2)}px`)
    }
    this.reset = () => {
      this.x = 0
      this.y = 0
      this.element.classList.remove("is-magnet")
      PROPS.forEach((p) => this.element.style.removeProperty(p))
    }
    this.hidden = () => { if (document.visibilityState === "hidden") this.reset() }
    this.element.addEventListener("pointermove", this.move)
    this.element.addEventListener("pointerleave", this.reset)
    this.element.addEventListener("pointercancel", this.reset)
    window.addEventListener("scroll", this.reset, { passive: true })
    window.addEventListener("blur", this.reset)
    document.addEventListener("visibilitychange", this.hidden)
  }

  disconnect() {
    this.element.removeEventListener("pointermove", this.move)
    this.element.removeEventListener("pointerleave", this.reset)
    this.element.removeEventListener("pointercancel", this.reset)
    window.removeEventListener("scroll", this.reset, { passive: true })
    window.removeEventListener("blur", this.reset)
    document.removeEventListener("visibilitychange", this.hidden)
    this.reset()
  }

  stopped() {
    const el = this.element
    return this.reduce.matches || document.documentElement.classList.contains("ss-reduce-motion") ||
      el.matches(":disabled") || el.hasAttribute("disabled") ||
      el.getAttribute("aria-disabled") === "true" || el.getAttribute("aria-busy") === "true"
  }
}
