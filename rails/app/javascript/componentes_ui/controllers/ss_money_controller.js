import { Controller } from "@hotwired/stimulus"
import { ssMoney, ssSplitCents, ssAmountExpression, ssIsExpression, ssFormat, ssMoneyInput, ssMoneyHidden, ssMoneyCents } from "componentes_ui/controllers/ss_intl"

// Dinheiro como caixa: os dígitos entram pela direita; o hidden guarda os centavos inteiros.
// Moeda do componente (currency, padrão BRL) e formato do <html lang> (Intl).
// v0.15: signed=false trava o sinal; expression=true aceita conta ("45+12,50"): o resultado
// aparece embaixo ("= R$ 57,50"), vai para o hidden e, ao sair do campo, vira o texto.
// v1.37.0 (f.ss_money_field), tudo opt-in:
// - unit="decimal" manda no hidden reais com ponto e 2 casas ("1234.56", coluna decimal); o padrão "cents"
//   continua os centavos inteiros ("123456"), então o Ss::MoneyInputComponent não muda.
// - zero=true: digitar só zeros é R$ 0,00 (hidden "0.00"), não vazio, para coluna NOT NULL gravar 0. Apagar
//   (backspace/delete) estando em R$ 0,00 limpa o campo; selecionar tudo e apagar também.
// - min/max em reais (vazio = sem limite): fora da faixa o campo fica inválido pelo setCustomValidity, com o
//   texto minText/maxText ("%{value}" vira o limite formatado), que o ss-validate do form mostra embaixo.
export default class extends Controller {
  static targets = ["input", "view", "hidden", "result"]
  static values = { currency: { type: String, default: "BRL" }, signed: { type: Boolean, default: true },
                    expression: Boolean, invalid: { type: String, default: "Conta ou valor inválido" },
                    unit: { type: String, default: "cents" }, zero: Boolean, min: String, max: String,
                    minText: { type: String, default: "O valor mínimo é %{value}" },
                    maxText: { type: String, default: "O valor máximo é %{value}" } }

  connect() {
    this.cents = ssMoneyCents(this.hiddenTarget.value, this.unitValue)
    if (this.hasRange()) this.checkRange(this.cents)
  }

  format(event) {
    if (this.expressionValue) return this.evaluate()
    let { cents, hidden, neg } = ssMoneyInput(this.inputTarget.value, { signed: this.signedValue, unit: this.unitValue, zero: this.zeroValue })
    // Em R$ 0,00 o backspace não sai do zero (os zeros que sobram ainda são zero): a 2ª tecla de apagar limpa.
    if (cents === 0 && this.cents === 0 && event?.inputType?.startsWith("delete")) cents = null
    this.cents = cents
    if (cents === null) {
      this.inputTarget.value = ""; this.hiddenTarget.value = ""; this.viewTarget.replaceChildren()
      this.checkRange(null)
      return this.changed()
    }
    const text = `${neg ? "-" : ""}${ssMoney(Math.abs(cents) / 100, this.currencyValue)}`
    this.inputTarget.value = text
    this.hiddenTarget.value = hidden
    this.viewTarget.replaceChildren(this.amount(text))
    this.checkRange(cents)
    this.toEnd()
    this.changed()
  }

  // Modo conta: o texto fica como a pessoa digitou; o hidden e o "= R$ …" acompanham.
  evaluate() {
    const raw = this.inputTarget.value
    const text = raw.replace(/^\s*(R\$|US\$|€|£|\$)\s*/, "")
    const cents = text.trim() ? ssAmountExpression(text) : null
    const ok = !text.trim() || (cents !== null && (this.signedValue || cents >= 0))
    this.inputTarget.setCustomValidity(ok ? "" : this.invalidValue)
    this.inputTarget.toggleAttribute("aria-invalid", !ok)
    this.cents = ok ? cents : null
    this.hiddenTarget.value = ok && cents !== null ? ssMoneyHidden(cents, this.unitValue) : ""
    if (ok) this.checkRange(this.cents)
    if (this.hasResultTarget) {
      this.resultTarget.replaceChildren()
      if (cents !== null && ok && ssIsExpression(text)) this.resultTarget.append("= ", this.amount(ssMoney(cents / 100, this.currencyValue)))
      else if (!ok) this.resultTarget.textContent = this.invalidValue
    }
    this.changed()
  }

  // Saiu do campo com conta válida: o texto vira o valor formatado.
  settle() {
    if (this.cents === null || this.cents === undefined || !ssIsExpression(this.inputTarget.value)) return
    this.inputTarget.value = ssMoney(this.cents / 100, this.currencyValue)
    if (this.hasResultTarget) this.resultTarget.replaceChildren()
  }

  key(e) {
    if (this.expressionValue) {
      if (e.key === "Enter") this.settle()
      return
    }
    if (e.key !== "-") return
    e.preventDefault()
    if (!this.signedValue) return
    const v = this.inputTarget.value
    this.inputTarget.value = v.startsWith("-") ? v.slice(1) : `-${v}`
    this.format()
  }

  // v1.37.0: faixa em reais (min/max). Vazio não é fora da faixa (o required cuida dele).
  hasRange() { return this.minValue !== "" || this.maxValue !== "" }

  checkRange(cents) {
    if (!this.hasRange()) return
    const min = this.limit(this.minValue), max = this.limit(this.maxValue)
    let msg = ""
    if (cents !== null && cents !== undefined) {
      if (min !== null && cents < min) msg = ssFormat(this.minTextValue, { value: ssMoney(min / 100, this.currencyValue) })
      else if (max !== null && cents > max) msg = ssFormat(this.maxTextValue, { value: ssMoney(max / 100, this.currencyValue) })
    }
    this.inputTarget.setCustomValidity(msg)
  }

  limit(text) { return text === "" ? null : ssMoneyCents(text, "decimal") }

  amount(text) {
    const [main, c, tail] = ssSplitCents(text)
    const small = document.createElement("small"); small.textContent = c
    const amount = document.createElement("span"); amount.className = "ss-amount"
    amount.append(main, small, tail)
    return amount
  }

  toEnd() { const n = this.inputTarget.value.length; requestAnimationFrame(() => this.inputTarget.setSelectionRange?.(n, n)) }

  changed() { this.hiddenTarget.dispatchEvent(new Event("change", { bubbles: true })) }
}
