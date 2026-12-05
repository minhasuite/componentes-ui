import { Controller } from "@hotwired/stimulus"

// Botão do Google (GIS) na largura do contêiner (Ss::GoogleButtonComponent(mode: :gis, width: :fill), v1.20.0). O Google
// só aceita a largura em pixels (200 a 400) no data-width do .g_id_signin: aqui ela sai da largura do contêiner. Se o
// script do Google ainda não desenhou, ele lê o data-width novo; se já desenhou (script em cache), desenha de novo.
export default class extends Controller {
  connect() {
    this.width = 0
    this.fit()
    this.onResize = () => { clearTimeout(this.timer); this.timer = setTimeout(() => this.fit(), 150) }
    addEventListener("resize", this.onResize)
  }

  disconnect() {
    removeEventListener("resize", this.onResize)
    clearTimeout(this.timer)
  }

  fit() {
    const button = this.element.querySelector(".g_id_signin")
    if (!button) return
    const width = Math.max(200, Math.min(400, Math.floor(this.element.clientWidth)))
    if (!width || width === this.width) return
    this.width = width
    button.dataset.width = String(width)
    const gis = window.google?.accounts?.id
    if (!gis || !button.firstElementChild) return
    const d = button.dataset
    button.replaceChildren()
    gis.renderButton(button, { type: d.type, shape: d.shape, size: d.size, theme: d.theme, text: d.text,
                               logo_alignment: d.logo_alignment, width, locale: d.locale })
  }
}
