import { Controller } from "@hotwired/stimulus"

// Tema, paleta e OLED no <html>, lembrados no navegador:
//   data-theme="light|dark" (sem = segue o sistema), data-palette="eucalipto…", data-oled.
//   <div data-controller="ss-theme">
//     <button data-action="ss-theme#set" data-ss-theme-theme-param="dark">Escuro</button>
//     <button data-action="ss-theme#set" data-ss-theme-theme-param="dark" data-ss-theme-oled-param="true">OLED</button>
//     <button data-action="ss-theme#set" data-ss-theme-theme-param="system">Auto</button>
//     <button data-action="ss-theme#set" data-ss-theme-palette-param="eucalipto">Eucalipto</button>
// Escolher claro ou escuro sem oled-param desliga o OLED. Várias instâncias na
// página ficam marcadas juntas (evento ss-theme:change na window).
// Qualquer slug vale (sem lista fixa): as paletas vêm de paletas/paletas.json. O target
// "name" (opcional) mostra o nome da paleta marcada (o title do botão dela).
export default class extends Controller {
  static targets = ["name"]

  connect() {
    // v1.3: a paleta do produto (a do <html> antes de qualquer escolha; o ss_theme_head já
    // guarda) é a "Cor do app": escolher "none" volta para ela, e não para a violeta.
    const root = document.documentElement
    if (root.dataset.palette && root.dataset.paletteDefault === undefined) root.dataset.paletteDefault = root.dataset.palette
    try {
      const t = localStorage.getItem("ss-theme"); if (t) this.write("theme", t)
      const p = localStorage.getItem("ss-palette"); if (p) this.write("palette", p)
      const o = localStorage.getItem("ss-oled"); if (o) this.write("oled", o === "true" ? "" : null)
    } catch (_) {}
    this.remark = () => this.mark()
    window.addEventListener("ss-theme:change", this.remark)
    this.mark()
  }

  disconnect() { window.removeEventListener("ss-theme:change", this.remark) }

  // v0.10.2: alterna claro/escuro a partir do que está na tela (botão "Tema" do menu).
  //   <button data-action="ss-theme#toggle">
  // v1.84.0: o novo tema se espalha em círculo a partir do botão (veja set).
  toggle(event) {
    this.set({ params: { theme: this.shownDark() ? "light" : "dark" }, currentTarget: event?.currentTarget })
  }

  // v1.84.0: quando o brilho que aparece na tela muda (claro ↔ escuro), o novo tema se espalha em
  // círculo a partir do botão clicado (event.currentTarget; sem ele, do centro da janela) até cobrir
  // a página, no tempo de --ss-dur-long com --ss-ease-standard. Paleta, OLED e "Auto" que não muda o
  // brilho ficam com o cruzamento de sempre. Menos movimento ou navegador sem View Transitions: troca direto.
  set(event = {}) {
    const params = event.params || {}
    const run = () => {
      if (params.theme) {
        this.write("theme", params.theme === "system" ? null : params.theme)
        this.store("theme", params.theme === "system" ? "none" : params.theme)
        if (params.oled === undefined) this.setOled(false)
      }
      if (params.oled !== undefined) this.setOled(params.oled === true || params.oled === "true")
      if (params.palette !== undefined) {
        const p = params.palette && params.palette !== "none" ? params.palette : null
        this.write("palette", p); this.store("palette", p || "none")
      }
    }
    // A troca vai num view transition (cruzamento suave); o callback roda depois, então
    // as marcas (aria-pressed) só são refeitas quando o DOM já mudou.
    const changed = () => window.dispatchEvent(new CustomEvent("ss-theme:change"))
    if (!document.startViewTransition || matchMedia("(prefers-reduced-motion: reduce)").matches) { run(); changed(); return }
    const before = this.shownDark()
    const after = params.theme ? params.theme === "dark" || (params.theme === "system" && this.systemDark()) : before
    if (after === before) {
      document.startViewTransition(run).updateCallbackDone.then(changed, changed)
      return
    }
    this.reveal(run, event.currentTarget).updateCallbackDone.then(changed, changed)
  }

  // O círculo: a marca data-ss-theme-reveal no <html> tira a animação de root (v09_acabamento.css) e o
  // clip-path do ::view-transition-new(root) cresce da origem até o canto mais distante. A marca guarda um
  // número da vez: um clique no meio da animação começa outra e só a última tira a marca.
  reveal(run, el) {
    const root = document.documentElement
    const w = window.innerWidth, h = window.innerHeight
    let x = w / 2, y = h / 2
    if (el && typeof el.getBoundingClientRect === "function") {
      const r = el.getBoundingClientRect()
      x = r.left + r.width / 2; y = r.top + r.height / 2
    }
    const radius = Math.hypot(Math.max(x, w - x), Math.max(y, h - y))
    const id = String((Number(root.dataset.ssThemeReveal) || 0) + 1)
    root.dataset.ssThemeReveal = id
    const clear = () => { if (root.dataset.ssThemeReveal === id) delete root.dataset.ssThemeReveal }
    let transition
    try { transition = document.startViewTransition(run) } catch (_) { clear(); run(); return { updateCallbackDone: Promise.resolve() } }
    transition.ready.then(() => {
      const css = getComputedStyle(root)
      root.animate(
        { clipPath: [`circle(0px at ${x}px ${y}px)`, `circle(${radius}px at ${x}px ${y}px)`] },
        { duration: this.ms(css.getPropertyValue("--ss-dur-long"), 400),
          easing: css.getPropertyValue("--ss-ease-standard").trim() || "cubic-bezier(.2, 0, 0, 1)",
          pseudoElement: "::view-transition-new(root)" }
      )
    }).catch(() => {})
    transition.finished.then(clear, clear)
    return transition
  }

  // Duração CSS (".4s", "400ms") em ms; sem token, o reserva.
  ms(value, fallback) {
    const v = String(value || "").trim(), n = parseFloat(v)
    if (!Number.isFinite(n)) return fallback
    return v.endsWith("ms") ? n : n * 1000
  }

  systemDark() { return matchMedia("(prefers-color-scheme: dark)").matches }

  // O brilho que aparece na tela: o data-theme do <html> ou, sem ele, o do sistema.
  shownDark() {
    const t = document.documentElement.dataset.theme
    return t === "dark" || (!t && this.systemDark())
  }

  setOled(on) { this.write("oled", on ? "" : null); this.store("oled", on ? "true" : "false") }

  write(kind, value) {
    const root = document.documentElement
    const none = value === null || value === undefined || value === "none"
    if (kind === "palette" && none && root.dataset.paletteDefault) { root.dataset.palette = root.dataset.paletteDefault; return }
    if (none) delete root.dataset[kind]
    else root.dataset[kind] = value
  }

  store(kind, value) { try { localStorage.setItem(`ss-${kind}`, value) } catch (_) {} }

  mark() {
    const root = document.documentElement
    const theme = root.dataset.theme || "system"
    const oled = root.dataset.oled !== undefined
    const cur = root.dataset.palette
    const palette = !cur || cur === root.dataset.paletteDefault ? "none" : cur
    this.element.querySelectorAll("[data-ss-theme-theme-param],[data-ss-theme-palette-param],[data-ss-theme-oled-param]").forEach((b) => {
      const d = b.dataset
      let on = false
      if (d.ssThemeThemeParam) {
        const wantsOled = d.ssThemeOledParam === "true"
        on = d.ssThemeThemeParam === theme && (theme !== "dark" || wantsOled === oled)
      } else if (d.ssThemeOledParam !== undefined) {
        on = (d.ssThemeOledParam === "true") === oled
      }
      if (d.ssThemePaletteParam !== undefined) {
        on = d.ssThemePaletteParam === palette || (palette === "none" && d.ssThemePaletteParam === "violeta")
        if (on && this.hasNameTarget) this.nameTarget.textContent = b.title || b.getAttribute("aria-label") || ""
      }
      b.setAttribute("aria-pressed", on ? "true" : "false")
    })
    // Faixa rolável (compacto): traz a paleta marcada para a vista, sem rolar a página.
    const chip = this.element.querySelector('.ss-pal-chip[aria-pressed="true"]')
    const strip = chip?.closest(".ss-theme-pal-grid")
    if (strip && strip.scrollWidth > strip.clientWidth) {
      const x = chip.offsetLeft - (strip.clientWidth - chip.offsetWidth) / 2
      if (x < strip.scrollLeft || x > strip.scrollLeft + strip.clientWidth - chip.offsetWidth) strip.scrollLeft = Math.max(0, x)
    }
  }
}
