import { Controller } from "@hotwired/stimulus"
import { ssDateCheck } from "componentes_ui/controllers/ss_datetime_br"

// Ss::PeriodPickerComponent (v1.46.0). Sem JS tudo é link GET; aqui só o que melhora com JS:
// - atalho dentro de um <form> com De/Até: preenche os dois campos (datas vindas do servidor em
//   data-from/data-to) e dispara UM change, no campo Até, que sobe até o form (o auto-envio do
//   form.ss-filters faz um envio só; o form com botão espera o "Gerar"). Sem form ou sem campos
//   (modo só atalhos), o link segue normal.
// - ao mudar De/Até: marca o atalho que bate, troca o título do mês (ou "Período personalizado")
//   e avisa no Até quando ele vem antes do De.
// v1.71.0: De e Até são o campo de data pt-BR da gem (ss-date-field: dd/mm/aaaa no visível, ISO no hidden com o
// from_name/to_name). Os alvos from/to são os hidden (ISO): o atalho escreve o ISO e o dd/mm/aaaa pelo ss-date-field
// sem change e dispara um change só, no Até. O min do Até é o De (o calendário dele desliga os dias antes do De).
// As setas do mês e o ← → são do ss-month-switcher (composição, sem copiar o JS dele).
export default class extends Controller {
  static targets = ["from", "to", "toField", "error", "title", "shortcut"]
  static values = { months: Array, custom: String, today: String }

  connect() { if (this.hasFromTarget && this.hasToTarget) this.limit() }

  field(target) {
    const el = target.closest("[data-controller~='ss-date-field']")
    return el && this.application.getControllerForElementAndIdentifier(el, "ss-date-field")
  }

  // O visível (dd/mm/aaaa) do campo, onde ficam o aria-invalid e o foco; sem o ss-date-field, o próprio alvo.
  visible(target) { return this.field(target)?.inputTarget || target }

  pick(event) {
    if (!this.hasFromTarget || !this.hasToTarget || !this.element.closest("form")) return
    event.preventDefault()
    const link = event.currentTarget
    const from = this.field(this.fromTarget), to = this.field(this.toTarget)
    if (from && to) {
      from.setIso(link.dataset.from, { silent: true })
      this.limit(link.dataset.from)
      to.setIso(link.dataset.to, { silent: true })
      this.sync()
      to.emit()
    } else {
      this.fromTarget.value = link.dataset.from
      this.toTarget.value = link.dataset.to
      this.sync()
      this.toTarget.dispatchEvent(new Event("change", { bubbles: true }))
    }
  }

  // O mínimo do Até é o De: o ss-date-field do Até desliga no calendário os dias antes dele e não aceita a data.
  limit(iso = this.fromTarget.value) {
    const box = this.toTarget.closest("[data-controller~='ss-date-field']")
    if (!box) { this.toTarget.min = iso || ""; return }
    const before = box.getAttribute("data-ss-date-field-min-value") || ""
    if (iso) box.setAttribute("data-ss-date-field-min-value", iso)
    else box.removeAttribute("data-ss-date-field-min-value")
    // Confere o Até já, sem esperar o minValueChanged (assíncrono): o auto-envio do filtro roda no mesmo change e o
    // requestSubmit precisa achar o Até inválido (De depois do Até não vai ao servidor com o to vazio).
    if ((iso || "") !== before) this.field(this.toTarget)?.recheck()
  }

  sync() {
    if (!this.hasFromTarget || !this.hasToTarget) return
    const a = this.fromTarget.value
    this.limit(a)
    // O Até digitado antes do De fica sem ISO no hidden (o ss-date-field recusa); o texto dele ainda vale para o aviso.
    const toInput = this.visible(this.toTarget)
    const b = this.toTarget.value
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
    const typed = b || (toInput === this.toTarget ? "" : ssDateCheck(toInput.value).iso)
    const bad = !!(a && typed && a > typed)
    if (bad) toInput.setAttribute("aria-invalid", "true")
    else toInput.removeAttribute("aria-invalid")
    // Mexe só no id do erro: outra dica que o campo tenha no aria-describedby fica.
    if (this.hasErrorTarget && this.errorTarget.id) {
      const ids = (toInput.getAttribute("aria-describedby") || "").split(/\s+/).filter((id) => id && id !== this.errorTarget.id)
      if (bad) ids.push(this.errorTarget.id)
      if (ids.length) toInput.setAttribute("aria-describedby", ids.join(" "))
      else toInput.removeAttribute("aria-describedby")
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
