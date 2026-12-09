// v1.37.0: a conta do ss-money (ssMoneyInput/ssMoneyHidden/ssMoneyCents do ss_intl.js) no modo decimal do
// f.ss_money_field e no de centavos de sempre. Roda com node (o v1_36_0_web_test.rb chama quando há node no PATH):
//   node rails/sample/test/js/ss_money_check.mjs
import { ssMoneyInput, ssMoneyHidden, ssMoneyCents } from "../../../app/javascript/componentes_ui/controllers/ss_intl.js"

let erros = 0
const igual = (nome, obtido, esperado) => {
  if (JSON.stringify(obtido) !== JSON.stringify(esperado)) { erros++; console.log("DIFERE:", nome, "obtido", JSON.stringify(obtido), "esperado", JSON.stringify(esperado)) }
}
const dec = { unit: "decimal", signed: false }
const decSigned = { unit: "decimal", signed: true }

// Digitar 123456 no modo decimal: R$ 1.234,56 e o hidden "1234.56".
igual("decimal 123456", ssMoneyInput("123456", dec).hidden, "1234.56")
igual("decimal já formatado", ssMoneyInput("R$ 1.234,567", dec).hidden, "12345.67")
igual("decimal centavos", ssMoneyInput("5", dec).hidden, "0.05")
igual("decimal 10000", ssMoneyInput("10000", dec).hidden, "100.00")
// Centavos (o padrão, o Ss::MoneyInputComponent): inteiro.
igual("cents 123456", ssMoneyInput("123456").hidden, "123456")
igual("cents padrão com sinal", ssMoneyInput("-R$ 12,50").hidden, "-1250")
// Apagar tudo: vazio, não 0.
igual("vazio", ssMoneyInput("", dec), { cents: null, hidden: "", neg: false })
igual("só R$", ssMoneyInput("R$ ", dec).hidden, "")
igual("só zeros (componente)", ssMoneyInput("0").hidden, "")
// zero: true (o f.ss_money_field): digitar 0 é R$ 0,00, não vazio (coluna NOT NULL grava 0); sem dígito segue vazio.
const decZero = { unit: "decimal", signed: false, zero: true }
igual("zero decimal", ssMoneyInput("0", decZero), { cents: 0, hidden: "0.00", neg: false })
igual("zero já formatado", ssMoneyInput("R$ 0,00", decZero).hidden, "0.00")
igual("zero cents", ssMoneyInput("00", { unit: "cents", zero: true }).hidden, "0")
igual("zero sem dígito", ssMoneyInput("R$ ", decZero).hidden, "")
igual("zero vazio", ssMoneyInput("", decZero).hidden, "")
igual("zero e depois 5", ssMoneyInput("R$ 0,005", decZero).hidden, "0.05")
igual("zero com sinal", ssMoneyInput("-0", { ...decZero, signed: true }), { cents: 0, hidden: "0.00", neg: false })
igual("só o sinal", ssMoneyInput("-", decSigned).hidden, "")
// O "-" só vale com signed.
igual("negativo sem signed", ssMoneyInput("-R$ 12,50", dec).hidden, "12.50")
igual("negativo com signed", ssMoneyInput("-R$ 12,50", decSigned).hidden, "-12.50")
igual("negativo com signed (cents)", ssMoneyInput("-1250", decSigned).cents, -1250)
// Ida e volta do hidden.
igual("hidden decimal", ssMoneyHidden(-5, "decimal"), "-0.05")
igual("hidden null", ssMoneyHidden(null, "decimal"), "")
igual("cents de decimal", ssMoneyCents("1234.56", "decimal"), 123456)
igual("cents de cents", ssMoneyCents("123456"), 123456)
igual("cents vazio", ssMoneyCents("", "decimal"), null)
igual("cents de 0.29", ssMoneyCents("0.29", "decimal"), 29)

console.log(`ss-money: ${erros} erros`)
process.exit(erros ? 1 : 0)
