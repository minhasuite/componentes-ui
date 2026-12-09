import { Controller } from "@hotwired/stimulus"

// Campos que aparecem conforme a escolha de um <select> (v0.23.4): o formulário que muda pelo tipo
// (tipo de card, ação de um gesto), sem CSS nem JS do produto.
//   <div data-controller="ss-reveal">
//     <select data-ss-reveal-target="source" data-action="change->ss-reveal#update">…</select>
//     <div data-ss-reveal-for="tile button">só para tile e button</div>
//   </div>
// O item aparece quando o valor escolhido está na lista dele (separada por espaço) e some (hidden) nos
// outros casos. Cada controller só cuida dos itens que são dele: um ss-reveal dentro de outro (um bloco
// por gesto dentro do formulário do card) não se mistura. Sem source, nada some.
// v1.4.1: o source também pode ser um grupo de rádios (f.ss_radio_buttons com data: { ss_reveal_target: "source",
// action: "change->ss-reveal#update" }): vale o valor do marcado (nenhum marcado = "").
//   <%= f.ss_radio_buttons :kind, [["Numa loja", "store"], ["Na empresa toda", "period"]],
//                          data: { ss_reveal_target: "source", action: "change->ss-reveal#update" } %>
//   <div data-ss-reveal-for="store">…</div>
//
// v1.31.0 (opt-in; sem os atributos novos o comportamento é o de antes):
// - Mais de uma fonte: cada source ganha um nome (data-ss-reveal-name="metric"); o item diz a condição em
//   data-ss-reveal-when: condições separadas por espaço valem juntas (E); em cada uma, "nome=a|b" vale se o
//   valor é a OU b, "nome!=a|b" se não é nenhum deles; "nome=" = vazio, "nome!=" = preenchido.
//     <select data-ss-reveal-target="source" data-ss-reveal-name="metric" …>
//     <select data-ss-reveal-target="source" data-ss-reveal-name="flow" …>
//     <div data-ss-reveal-when="metric=avg_hours flow=pipe:12">fases do fluxo 12</div>
//   Um input hidden também serve de source (valor fixo). data-ss-reveal-for continua lendo a fonte sem nome
//   (ou a primeira, se todas têm nome); o item com os dois atributos precisa valer nos dois.
// - Desligar o que está escondido: data-ss-reveal-disable-value="true" no controller põe disabled nos input,
//   select e textarea dos itens escondidos (não vão no POST nem pedem required) e tira ao mostrar. Campo que já
//   nasceu disabled continua disabled. Cada controller só religa o que ele mesmo desligou (marca em
//   data-ss-reveal-off), então um ss-reveal dentro de outro não religa o campo que o de fora escondeu.
const FIELDS = "input, select, textarea"
const ITEMS = "[data-ss-reveal-for], [data-ss-reveal-when]"
let seq = 0

export default class extends Controller {
  static targets = ["source"]
  static values = { disable: Boolean }

  connect() {
    this.uid ||= `r${++seq}`
    this.update()
  }

  update() {
    const own = this.sourceTargets.filter((s) => s.closest("[data-controller~='ss-reveal']") === this.element)
    if (!own.length) return
    const unnamed = own.filter((s) => !s.dataset.ssRevealName)
    const value = this.#valueOf(unnamed.length ? unnamed : own)
    const named = {}
    own.filter((s) => s.dataset.ssRevealName).forEach((s) => (named[s.dataset.ssRevealName] ||= []).push(s))
    const values = Object.fromEntries(Object.entries(named).map(([k, list]) => [k, this.#valueOf(list)]))
    const items = [...this.element.querySelectorAll(ITEMS)]
      .filter((el) => el.parentElement?.closest("[data-controller~='ss-reveal']") === this.element)
    items.forEach((el) => {
      let show = true
      if (el.dataset.ssRevealFor !== undefined) show = el.dataset.ssRevealFor.split(/\s+/).includes(value)
      if (el.dataset.ssRevealWhen !== undefined) show &&= this.#matches(el.dataset.ssRevealWhen, values)
      el.hidden = !show
    })
    if (this.disableValue) this.#toggleFields(items.filter((el) => el.hidden))
  }

  // Rádios: o marcado (nenhum = ""); senão o primeiro elemento (select, input, hidden).
  #valueOf(list) {
    const radios = list.filter((s) => s.type === "radio")
    return radios.length ? (radios.find((r) => r.checked)?.value ?? "") : list[0].value
  }

  #matches(when, values) {
    return when.trim().split(/\s+/).filter(Boolean).every((cond) => {
      const m = cond.match(/^([^=!]+)(!?=)(.*)$/)
      if (!m) return true
      const hit = m[3].split("|").includes(values[m[1]] ?? "")
      return m[2] === "=" ? hit : !hit
    })
  }

  #toggleFields(hiddenItems) {
    this.element.querySelectorAll(FIELDS).forEach((f) => {
      const marks = (f.dataset.ssRevealOff || "").split(/\s+/).filter(Boolean)
      const mine = marks.includes(this.uid)
      if (!marks.length && f.disabled) return // nasceu disabled (ou é de quem não marca): não é nosso
      const off = hiddenItems.some((el) => el.contains(f))
      const next = off ? (mine ? marks : [...marks, this.uid]) : marks.filter((m) => m !== this.uid)
      if (next.length) {
        f.disabled = true
        f.dataset.ssRevealOff = next.join(" ")
      } else if (mine) {
        f.disabled = false
        delete f.dataset.ssRevealOff
      }
    })
  }
}
