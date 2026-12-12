import { Controller } from "@hotwired/stimulus"
import {
  ssDateMask, ssDateCheck, ssTimeMask, ssTimeCheck, ssIsoParts, ssIsoToBr, ssIso, ssBr, ssToday, ssAddDays, ssAddMonths,
  ssWeekday, ssMonthWeeks, ssDaysInMonth, ssCaretAfterDigits
} from "componentes_ui/controllers/ss_datetime_br"

// v1.49.0: data em pt-BR (f.ss_date_br_field e os campos do Ss::DateRangeComponent). O input visível é texto
// (dd/mm/aaaa, teclado numérico, sem name); o hidden leva o ISO (aaaa-mm-dd) com o name. A conta é a do
// ss_datetime_br.js. O ss-time-field (f.ss_time_br_field) é este mesmo controller com kind "time" e sem calendário.
// - Digitar só números: as barras entram sozinhas; apagar a barra apaga o número de antes; "/" depois de um dígito
//   completa o zero (5/ → 05/). Colar 25/12/2026 ou 2026-12-25 funciona.
// - Data que não existe, incompleta ou fora de min/max: setCustomValidity com o texto da gem, que o ss-validate do
//   ss_form_with mostra embaixo; o hidden só recebe data que vale.
// - change: o do input visível (que viria com o texto) não passa; o campo dispara um change no input visível quando o
//   ISO muda (data completa e válida enquanto digita; vazio ou inválido só ao sair), já com o hidden preenchido. Quem
//   ouve o change lê o valor no hidden (.ss-field input[type=hidden]) ou no FormData.
// - Calendário da gem (não o seletor do navegador, que sai no idioma dele): botão ao lado, domingo a sábado, hoje
//   marcado, dias fora de min/max desligados; setas movem o dia, PageUp/PageDown o mês, Esc fecha e devolve o foco.
export default class extends Controller {
  static targets = ["input", "hidden", "button"]
  static values = { kind: { type: String, default: "date" }, min: String, max: String, minText: String, texts: Object }

  connect() {
    this.last = this.hiddenTarget.value
    if (this.inputTarget.value) this.inputTarget.value = this.mask(this.inputTarget.value)
    this.validate()
    this.onChange = (e) => {
      if (this.emitting || e.target !== this.inputTarget) return
      e.stopPropagation()
      this.update()
    }
    this.element.addEventListener("change", this.onChange, true)
  }

  disconnect() {
    this.element.removeEventListener("change", this.onChange, true)
    this.close({ focus: false })
    this.cal?.remove()
    this.cal = null
  }

  // Limite trocado por fora (o De do período): confere de novo, sem disparar change (não reenvia filtro sozinho).
  minValueChanged() { this.recheck() }
  maxValueChanged() { this.recheck() }
  recheck() {
    if (!this.onChange) return
    this.hiddenTarget.value = this.validate()
    this.last = this.hiddenTarget.value
  }

  get time() { return this.kindValue === "time" }
  mask(text, opts) { return this.time ? ssTimeMask(text, opts) : ssDateMask(text, opts) }
  check() {
    if (this.time) return ssTimeCheck(this.inputTarget.value)
    const { iso, error } = ssDateCheck(this.inputTarget.value, { min: this.minValue, max: this.maxValue })
    return { value: iso, error }
  }

  // Textos do servidor (componentes_ui.date_field.*, no data-*-texts-value).
  t(key, fallback = "") { return this.textsValue[key] ?? fallback }

  message(error) {
    if (error === "min" && this.minTextValue) return this.minTextValue
    const date = ssIsoToBr(error === "min" ? this.minValue : this.maxValue)
    return String(this.t(this.time ? `time_${error}` : error, error)).replace("%{date}", date)
  }

  // input: reformata, põe o cursor depois do mesmo número de dígitos e confere.
  // Colar (ou input sem inputType, posto por código) aceita ISO e d/m/aaaa; digitar e apagar é só a máscara.
  format(e) {
    const el = this.inputTarget
    const end = el.selectionEnd ?? el.value.length
    const before = el.value.slice(0, end).replace(/\D/g, "").length
    const typing = /^(insertText|insertCompositionText|delete)/.test(e?.inputType || "")
    const out = this.mask(el.value, { paste: !typing })
    if (out !== el.value) {
      el.value = out
      if (document.activeElement === el) { const pos = ssCaretAfterDigits(out, before); el.setSelectionRange(pos, pos) }
    }
    this.update({ typing: true })
  }

  key(e) {
    const el = this.inputTarget
    const s = el.selectionStart, t = el.selectionEnd
    if (!this.time && e.altKey && e.key === "ArrowDown") { e.preventDefault(); this.open(); return }
    if (s === null || s !== t) return
    const sep = this.time ? ":" : "/"
    if (e.key === "Backspace" && s > 0 && el.value[s - 1] === sep) el.setSelectionRange(s - 1, s - 1)
    else if (e.key === "Delete" && el.value[s] === sep) el.setSelectionRange(s + 1, s + 1)
    else if ((this.time ? /^[:hH.]$/ : /^[/.-]$/).test(e.key)) {
      e.preventDefault()
      const head = el.value.slice(0, s)
      if (s === el.value.length && (this.time ? /^\d$/ : /(^|\/)\d$/).test(head)) {
        el.value = `${head.slice(0, -1)}0${head.slice(-1)}`
        this.format()
      }
    }
  }

  validate() {
    const { value, error } = this.check()
    this.inputTarget.setCustomValidity(error ? this.message(error) : "")
    return value
  }

  update({ typing = false } = {}) {
    const value = this.validate()
    this.hiddenTarget.value = value
    if (value !== this.last && (value || !typing)) this.emit()
  }

  emit() {
    this.last = this.hiddenTarget.value
    this.emitting = true
    try { this.inputTarget.dispatchEvent(new Event("change", { bubbles: true })) } finally { this.emitting = false }
  }

  // Valor posto por fora (atalho do período): ISO ou "". v1.59.0: silent: true escreve sem disparar change (o
  // PeriodPicker preenche De e Até e dispara um change só, pelo emit() do Até).
  setIso(iso, { silent = false } = {}) {
    this.inputTarget.value = ssIsoToBr(iso)
    if (!silent) return this.update()
    this.hiddenTarget.value = this.validate()
    this.last = this.hiddenTarget.value
  }

  // ── calendário ─────────────────────────────────────────────────────────────────────────────────────────────
  toggle() { this.isOpen ? this.close() : this.open() }

  get isOpen() { return !!this.cal && this.cal.dataset.open === "true" }

  inRange(p) {
    const iso = ssIso(p)
    return !(this.minValue && iso < this.minValue) && !(this.maxValue && iso > this.maxValue)
  }

  clamp(p) {
    const min = ssIsoParts(this.minValue), max = ssIsoParts(this.maxValue)
    if (min && ssIso(p) < ssIso(min)) return min
    if (max && ssIso(p) > ssIso(max)) return max
    return p
  }

  open() {
    if (this.inputTarget.disabled || this.inputTarget.readOnly || this.time) return
    if (!this.cal) this.build()
    this.focusDay = this.clamp(ssIsoParts(this.hiddenTarget.value) || ssToday())
    this.render()
    this.cal.dataset.open = "true"
    if (this.cal.showPopover) this.cal.showPopover(); else this.cal.hidden = false
    this.buttonTarget.setAttribute("aria-expanded", "true")
    this.place()
    this.dayButton(this.focusDay)?.focus()
    this.onOutside = (e) => { if (!this.cal.contains(e.target) && !this.buttonTarget.contains(e.target)) this.close({ focus: false }) }
    this.onMove = () => this.place()
    document.addEventListener("pointerdown", this.onOutside, true)
    window.addEventListener("scroll", this.onMove, true)
    window.addEventListener("resize", this.onMove)
  }

  close({ focus = true } = {}) {
    if (!this.isOpen) return
    this.cal.dataset.open = "false"
    if (this.cal.hidePopover) { try { this.cal.hidePopover() } catch { /* já fechado */ } } else this.cal.hidden = true
    this.buttonTarget.setAttribute("aria-expanded", "false")
    document.removeEventListener("pointerdown", this.onOutside, true)
    window.removeEventListener("scroll", this.onMove, true)
    window.removeEventListener("resize", this.onMove)
    if (focus) this.buttonTarget.focus()
  }

  build() {
    const cal = document.createElement("div")
    cal.className = "ss-cal"
    cal.id = `${this.inputTarget.id}-cal`
    cal.setAttribute("role", "dialog")
    cal.setAttribute("aria-label", this.t("calendar"))
    if (cal.showPopover) cal.setAttribute("popover", "manual"); else cal.hidden = true
    cal.addEventListener("keydown", (e) => this.calKey(e))
    cal.addEventListener("click", (e) => this.calClick(e))
    cal.addEventListener("focusout", (e) => {
      if (this.isOpen && e.relatedTarget && !cal.contains(e.relatedTarget) && e.relatedTarget !== this.buttonTarget) this.close({ focus: false })
    })
    this.buttonTarget.setAttribute("aria-controls", cal.id)
    this.buttonTarget.after(cal)
    this.cal = cal
  }

  render() {
    const p = this.focusDay
    const months = this.t("months", [])
    const short = this.t("weekdays_short", [])
    const long = this.t("weekdays", [])
    const today = ssIso(ssToday())
    const chosen = this.hiddenTarget.value
    const title = String(this.t("month_year", "%{month} %{year}")).replace("%{month}", months[p.m - 1] ?? p.m).replace("%{year}", p.y)
    const prevLast = ssAddMonths({ y: p.y, m: p.m, d: 1 }, -1)
    prevLast.d = ssDaysInMonth(prevLast.y, prevLast.m)
    const nextFirst = ssAddMonths({ y: p.y, m: p.m, d: 1 }, 1)
    const h = (tag, attrs = {}, ...kids) => {
      const el = document.createElement(tag)
      for (const [k, v] of Object.entries(attrs)) if (v !== null && v !== undefined && v !== false) el.setAttribute(k, v === true ? "" : v)
      el.append(...kids)
      return el
    }
    const titleId = `${this.cal.id}-title`
    const head = h("div", { class: "ss-cal-head" },
      h("button", { type: "button", class: "ss-cal-nav", "data-step": "-1", "aria-label": this.t("prev"), disabled: !this.inRange(prevLast) && !!this.minValue }, "‹"),
      h("strong", { class: "ss-cal-title", id: titleId, "aria-live": "polite" }, title),
      h("button", { type: "button", class: "ss-cal-nav", "data-step": "1", "aria-label": this.t("next"), disabled: !this.inRange(nextFirst) && !!this.maxValue }, "›"))
    const thead = h("thead", {}, h("tr", {}, ...[0, 1, 2, 3, 4, 5, 6].map((i) => h("th", { scope: "col", abbr: long[i] ?? null }, short[i] ?? ""))))
    const rows = ssMonthWeeks(p.y, p.m).map((week) => h("tr", {}, ...week.map((c) => {
      if (!c) return h("td")
      const iso = ssIso(c)
      const label = String(this.t("day_label", "%{day}/%{month}/%{year}")).replace("%{day}", c.d).replace("%{month}", months[c.m - 1] ?? c.m).replace("%{year}", c.y)
      return h("td", {}, h("button", {
        type: "button", class: "ss-cal-day num", "data-iso": iso, tabindex: c.d === p.d ? "0" : "-1", "aria-label": label,
        "aria-pressed": iso === chosen ? "true" : "false", "aria-current": iso === today ? "date" : null, disabled: !this.inRange(c)
      }, String(c.d)))
    })))
    const grid = h("table", { class: "ss-cal-grid", "aria-labelledby": titleId }, thead, h("tbody", {}, ...rows))
    this.cal.replaceChildren(head, grid)
  }

  dayButton(p) { return this.cal?.querySelector(`[data-iso="${ssIso(p)}"]`) }

  moveTo(p) {
    const next = this.clamp(p)
    const sameMonth = next.y === this.focusDay.y && next.m === this.focusDay.m
    this.focusDay = next
    if (!sameMonth) this.render()
    this.cal.querySelectorAll(".ss-cal-day").forEach((b) => { b.tabIndex = b.dataset.iso === ssIso(next) ? 0 : -1 })
    this.dayButton(next)?.focus()
  }

  calKey(e) {
    if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); this.close(); return }
    if (!e.target.classList?.contains("ss-cal-day")) return
    const p = this.focusDay
    const w = ssWeekday(p)
    const moves = {
      ArrowLeft: () => ssAddDays(p, -1), ArrowRight: () => ssAddDays(p, 1), ArrowUp: () => ssAddDays(p, -7), ArrowDown: () => ssAddDays(p, 7),
      Home: () => ssAddDays(p, -w), End: () => ssAddDays(p, 6 - w),
      PageUp: () => ssAddMonths(p, e.shiftKey ? -12 : -1), PageDown: () => ssAddMonths(p, e.shiftKey ? 12 : 1)
    }
    if (!moves[e.key]) return
    e.preventDefault()
    this.moveTo(moves[e.key]())
  }

  calClick(e) {
    const nav = e.target.closest(".ss-cal-nav")
    if (nav) {
      const step = +nav.dataset.step
      const target = this.clamp(ssAddMonths(this.focusDay, step))
      this.focusDay = target
      this.render()
      this.cal.querySelector(`.ss-cal-nav[data-step="${step}"]`)?.focus()
      return
    }
    const day = e.target.closest(".ss-cal-day")
    if (!day || day.disabled) return
    const p = ssIsoParts(day.dataset.iso)
    this.inputTarget.value = ssBr(p)
    this.update()
    this.close({ focus: false })
    this.inputTarget.focus()
  }

  // Embaixo do campo (ou em cima, se não couber), sem sair da tela. O popover fica na camada de cima: o painel do
  // "+ Filtro" ou a folha lateral não cortam o calendário.
  place() {
    if (!this.isOpen) return
    const box = this.inputTarget.closest(".ss-date-box") || this.inputTarget
    const r = box.getBoundingClientRect()
    const cw = this.cal.offsetWidth, ch = this.cal.offsetHeight, gap = 6, edge = 8
    let top = r.bottom + gap
    if (top + ch > window.innerHeight - edge && r.top - gap - ch >= edge) top = r.top - gap - ch
    const left = Math.max(edge, Math.min(r.left, window.innerWidth - cw - edge))
    this.cal.style.top = `${Math.round(top)}px`
    this.cal.style.left = `${Math.round(left)}px`
  }
}
