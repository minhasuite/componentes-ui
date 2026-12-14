import { Controller } from "@hotwired/stimulus"
import { ssIso, ssToday, ssAddDays, ssDaysInMonth } from "componentes_ui/controllers/ss_datetime_br"

// Atalhos de período: preenche De/Até e marca o atalho que bate com as datas.
// v1.49.0: De e Até são o campo de data pt-BR da gem (ss-date-field: dd/mm/aaaa no visível, ISO no hidden com o
// from_name/to_name). Os alvos from/to são os hidden (ISO); o atalho escreve pelo ss-date-field, que mostra
// dd/mm/aaaa, confere e dispara o change. De depois de Até deixa o Até inválido (min do campo = De).
export default class extends Controller {
  static targets = ["from", "to"]

  connect() { this.sync() }

  field(target) {
    const el = target.closest("[data-controller~='ss-date-field']")
    return el && this.application.getControllerForElementAndIdentifier(el, "ss-date-field")
  }

  pick({ params: { range } }) {
    const [a, b] = this.compute(range)
    const set = (target, iso) => {
      const f = this.field(target)
      if (f) f.setIso(iso)
      else { target.value = iso; target.dispatchEvent(new Event("change", { bubbles: true })) }
    }
    set(this.fromTarget, a)
    this.limit()
    set(this.toTarget, b)
    this.sync()
  }

  sync() {
    const cur = `${this.fromTarget.value}|${this.toTarget.value}`
    this.element.querySelectorAll("[data-ss-date-range-range-param]").forEach((b) =>
      b.setAttribute("aria-pressed", this.compute(b.dataset.ssDateRangeRangeParam).join("|") === cur ? "true" : "false"))
    this.limit()
  }

  // O mínimo do Até é o De (o ss-date-field confere e marca o Até inválido quando o De passa dele).
  limit() {
    const box = this.toTarget.closest("[data-controller~='ss-date-field']")
    if (!box) return
    const before = box.getAttribute("data-ss-date-field-min-value") || ""
    if (this.fromTarget.value) box.setAttribute("data-ss-date-field-min-value", this.fromTarget.value)
    else box.removeAttribute("data-ss-date-field-min-value")
    // v1.71.0: confere o Até já (o minValueChanged é assíncrono e o auto-envio roda no mesmo change).
    if (this.fromTarget.value !== before) this.field(this.toTarget)?.recheck()
  }

  compute(range) {
    const t = ssToday()
    const y = t.y, m = t.m
    const prev = m === 1 ? { y: y - 1, m: 12 } : { y, m: m - 1 }
    switch (range) {
      case "today": return [ssIso(t), ssIso(t)]
      case "7d": return [ssIso(ssAddDays(t, -6)), ssIso(t)]
      case "month": return [ssIso({ y, m, d: 1 }), ssIso({ y, m, d: ssDaysInMonth(y, m) })]
      case "last_month": return [ssIso({ ...prev, d: 1 }), ssIso({ ...prev, d: ssDaysInMonth(prev.y, prev.m) })]
      default: return ["", ""]
    }
  }
}
