import { Controller } from "@hotwired/stimulus"

// Botão do Google (GIS) do Ss::GoogleButtonComponent(mode: :gis), v1.20.0.
// 1. Turbo: o script do Google só desenha o botão sozinho na carga inteira da página. Numa página que chega pelo Turbo
//    (navegação ou a resposta 422 de um formulário), o botão ficava vazio, e por isso os produtos punham
//    turbo-visit-control=reload, que recarregava a página e perdia o erro do login. Aqui: se o Google não desenhou,
//    inicializa pelo g_id_onload (client_id, callback global ou login_uri) e desenha.
// 2. width: :fill (fill-value): o Google só aceita a largura em pixels (200 a 400) no data-width; ela sai da largura do
//    contêiner, antes de o Google desenhar, e redesenha se ele já tinha desenhado noutra largura.
export default class extends Controller {
  static values = { fill: Boolean }

  connect() {
    this.width = 0
    this.fit()
    this.timers = [600, 1800].map((ms) => setTimeout(() => this.ensure(), ms))
    this.onLoad = () => setTimeout(() => this.ensure(), 300)
    this.script = this.element.querySelector("script[src*='accounts.google.com/gsi/client']")
    this.script?.addEventListener("load", this.onLoad)
    this.onResize = () => { clearTimeout(this.resizeTimer); this.resizeTimer = setTimeout(() => this.fit(), 150) }
    if (this.fillValue) addEventListener("resize", this.onResize)
  }

  disconnect() {
    this.timers?.forEach(clearTimeout)
    clearTimeout(this.resizeTimer)
    this.script?.removeEventListener("load", this.onLoad)
    removeEventListener("resize", this.onResize)
  }

  get button() { return this.element.querySelector(".g_id_signin") }
  get gis() { return window.google?.accounts?.id }

  fit() {
    const button = this.button
    if (!this.fillValue || !button) return
    const width = Math.max(200, Math.min(400, Math.floor(this.element.clientWidth)))
    if (!width || width === this.width) return
    this.width = width
    button.dataset.width = String(width)
    if (this.gis && button.firstElementChild) this.draw()
  }

  // O Google não desenhou (página do Turbo): inicializa e desenha. Desenhado, nada a fazer.
  ensure() {
    const button = this.button
    if (!this.gis || !button || button.firstElementChild) return
    const o = this.element.querySelector("#g_id_onload")?.dataset
    if (!o?.client_id) return
    const config = { client_id: o.client_id, auto_select: false, itp_support: o.itp_support === "true", context: o.context }
    if (o.callback && typeof window[o.callback] === "function") config.callback = window[o.callback]
    else if (o.login_uri) Object.assign(config, { login_uri: o.login_uri, ux_mode: "redirect" })
    else return
    this.gis.initialize(config)
    this.draw()
  }

  draw() {
    const button = this.button
    const d = button.dataset
    button.replaceChildren()
    this.gis.renderButton(button, { type: d.type, shape: d.shape, size: d.size, theme: d.theme, text: d.text,
                                    logo_alignment: d.logo_alignment, width: Number(d.width), locale: d.locale })
  }
}
