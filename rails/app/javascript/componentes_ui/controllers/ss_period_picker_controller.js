import { Controller } from "@hotwired/stimulus"

// Ss::PeriodPickerComponent (v1.46.0). Sem JS tudo é link GET; aqui só o que melhora com JS:
// - atalho dentro de um <form> com De/Até: preenche os dois campos (datas vindas do servidor em
//   data-from/data-to) e dispara UM change, no campo Até, que sobe até o form (o auto-envio do
//   form.ss-filters faz um envio só; o form com botão espera o "Gerar"). Sem form ou sem campos
//   (modo só atalhos), o link segue normal.
// - ao mudar De/Até: marca o atalho que bate, troca o título do mês (ou "Período personalizado")
//   e avisa no Até quando ele vem antes do De.
// As setas do mês e o ← → são do ss-month-switcher (composição, sem copiar o JS dele).
export default class extends Controller {
  static targets = ["from", "to", "toField", "error", "title", "shortcut"]
  static values = { months: Array, custom: String, today: String }

  pick(event) {
    if (!this.hasFromTarget || !this.hasToTarget || !this.element.closest("form")) return
    event.preventDefault()
    const link = event.currentTarget
    this.fromTarget.value = link.dataset.from
    this.toTarget.value = link.dataset.to
    this.sync()
    this.toTarget.dispatchEvent(new Event("change", { bubbles: true }))
  }

  sync() {
    if (!this.hasFromTarget || !this.hasToTarget) return
    const a = this.fromTarget.value, b = this.toTarget.value
    this.shortcutTargets.forEach((l) => {
      const on = l.dataset.from === a && (l.dataset.to === b || (l.dataset.altTo && l.dataset.altTo === b))
      if (on) l.setAttribute("aria-current", "true")
      else l.removeAttribute("aria-current")
    })
    if (this.hasTitleTarget) {
      const m = this.monthOf(a, b)
      this.titleTarget.textContent = m ? this.titleOf(m) : this.customValue
      this.titleTarget.classList.toggle("is-neutral", !m)
    }
    this.toTarget.min = a || ""
    const bad = !!(a && b && a > b)
    if (bad) {
      this.toTarget.setAttribute("aria-invalid", "true")
      if (this.hasErrorTarget) this.toTarget.setAttribute("aria-describedby", this.errorTarget.id)
    } else {
      this.toTarget.removeAttribute("aria-invalid")
      this.toTarget.removeAttribute("aria-describedby")
    }
    if (this.hasToFieldTarget) this.toFieldTarget.classList.toggle("is-invalid", bad)
  }

  // [ano, mês] quando a = 1º dia e b = último dia do mesmo mês (ou hoje, no mês corrente).
  monthOf(a, b) {
    const ma = /^(\d{4})-(\d{2})-01$/.exec(a)
    if (!ma || !b) return null
    const y = +ma[1], m = +ma[2]
    const last = `${ma[1]}-${ma[2]}-${String(new Date(y, m, 0).getDate()).padStart(2, "0")}`
    const today = this.todayValue
    if (b === last || (today.startsWith(`${ma[1]}-${ma[2]}-`) && b === today)) return [y, m]
    return null
  }

  titleOf([y, m]) {
    const name = String(this.monthsValue[m - 1] || "")
    return `${name.charAt(0).toUpperCase()}${name.slice(1)} ${y}`
  }
}
