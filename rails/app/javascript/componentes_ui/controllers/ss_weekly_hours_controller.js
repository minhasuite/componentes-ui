import { Controller } from "@hotwired/stimulus"

// v1.86.0: horário por dia da semana (Ss::WeeklyHoursComponent; par do SsWeeklyHours).
// toggle: a chave Aberto/Fechado do dia (change de um input[role=switch] dentro da peça). Fechar esconde as faixas
// e desliga os campos (disabled não vai no POST); abrir um dia sem faixa copia as faixas do dia aberto anterior na
// ordem da tela (senão, uma faixa vazia) e põe o foco no 1º campo.
// add: faixa nova (vazia) a partir do <template>, com o name e o aria-label do dia; foco no início dela.
// remove: tira a faixa; tirar a última fecha o dia (a chave desliga e recebe o foco).
// Sem JS o "Adicionar faixa" e os × ficam escondidos; a chave funciona pelo hidden closed.
// Evento ss-weekly-hours:change (detail: { wday }) a cada mudança de faixa ou de dia.
export default class extends Controller {
  static targets = ["day", "ranges", "closedText", "add", "template", "live"]
  static values = { name: String, opens: String, closes: String, added: String, removed: String }

  connect() {
    this.dayTargets.forEach((day) => this.sync(day))
  }

  toggle(event) {
    const sw = event.target
    if (!sw.matches?.("input[role=switch]")) return
    const day = sw.closest("[data-ss-weekly-hours-target~='day']")
    if (!day) return
    if (sw.checked && this.rangeRows(day).length === 0) this.copyPrevious(day)
    this.sync(day)
    if (sw.checked) this.rangeRows(day)[0]?.querySelector("input")?.focus()
    this.changed(day)
  }

  add(event) {
    event?.preventDefault()
    const day = event.currentTarget.closest("[data-ss-weekly-hours-target~='day']")
    if (!day) return
    const row = this.append(day, "", "")
    this.sync(day)
    row.querySelector("input")?.focus()
    this.announce(this.addedValue)
    this.changed(day)
  }

  remove(event) {
    event?.preventDefault()
    const row = event.currentTarget.closest(".ss-weekly-hours-range")
    const day = row?.closest("[data-ss-weekly-hours-target~='day']")
    if (!day) return
    row.remove()
    const sw = this.switchOf(day)
    if (this.rangeRows(day).length === 0 && sw) {
      sw.checked = false
      this.sync(day)
      sw.focus()
    } else {
      this.sync(day)
      ;(this.rangeRows(day).at(-1)?.querySelector("input") || this.part(day, "add"))?.focus()
    }
    this.announce(this.removedValue)
    this.changed(day)
  }

  // Liga o que o dia mostra ao estado da chave.
  sync(day) {
    const sw = this.switchOf(day)
    const open = sw ? sw.checked : true
    day.classList.toggle("is-closed", !open)
    const ranges = this.part(day, "ranges")
    if (ranges) ranges.hidden = !open
    const closed = this.part(day, "closedText")
    if (closed) closed.hidden = open
    const add = this.part(day, "add")
    if (add) add.hidden = !open
    day.querySelectorAll(".ss-weekly-hours-range input").forEach((i) => { i.disabled = !open })
    day.querySelectorAll(".ss-weekly-hours-remove").forEach((b) => { b.hidden = false })
  }

  // As faixas do dia aberto anterior (na ordem da tela), ou uma vazia.
  copyPrevious(day) {
    const days = this.dayTargets
    for (let i = days.indexOf(day) - 1; i >= 0; i--) {
      const prev = days[i]
      if (!this.switchOf(prev)?.checked) continue
      const rows = this.rangeRows(prev)
      if (rows.length === 0) continue
      rows.forEach((r) => this.append(day, this.value(r, "start"), this.value(r, "end")))
      return
    }
    this.append(day, "", "")
  }

  append(day, start, end) {
    const wday = day.dataset.wday
    const dayName = day.querySelector(".ss-weekly-hours-name")?.textContent?.trim() || ""
    const row = this.templateTarget.content.firstElementChild.cloneNode(true)
    const invalid = day.classList.contains("is-invalid")
    const errorId = day.querySelector(".ss-field-error")?.id
    for (const [part, label, value] of [["start", this.opensValue, start], ["end", this.closesValue, end]]) {
      const input = row.querySelector(`[data-ss-weekly-hours-part='${part}']`)
      if (!input) continue
      input.name = `${this.nameValue}[${wday}][ranges][][${part}]`
      input.value = value || ""
      input.setAttribute("aria-label", `${label}, ${dayName}`)
      if (invalid) {
        input.setAttribute("aria-invalid", "true")
        if (errorId) input.setAttribute("aria-describedby", errorId)
      }
    }
    this.part(day, "ranges")?.append(row)
    return row
  }

  rangeRows(day) { return [...(this.part(day, "ranges")?.querySelectorAll(".ss-weekly-hours-range") || [])] }
  switchOf(day) { return day.querySelector("input[role=switch]") }
  part(day, name) { return day.querySelector(`[data-ss-weekly-hours-target~='${name}']`) }
  value(row, part) { return row.querySelector(`[data-ss-weekly-hours-part='${part}']`)?.value || "" }

  changed(day) { this.dispatch("change", { prefix: "ss-weekly-hours", detail: { wday: Number(day.dataset.wday) } }) }

  announce(text) { if (this.hasLiveTarget && text) this.liveTarget.textContent = text }
}
