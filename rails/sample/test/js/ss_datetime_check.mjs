// v1.49.0: a conta do campo de data e hora em pt-BR (ss_datetime_br.js: f.ss_date_br_field, f.ss_time_br_field e o
// Ss::DateRangeComponent). Roda com node e se roda de novo em America/Sao_Paulo e em UTC (o fuso do navegador não pode
// trocar o dia). O v1_49_0_web_test.rb chama quando há node no PATH:  node rails/sample/test/js/ss_datetime_check.mjs
import { spawnSync } from "node:child_process"
import { fileURLToPath } from "node:url"
import * as dt from "../../../app/javascript/componentes_ui/controllers/ss_datetime_br.js"

const ZONES = ["America/Sao_Paulo", "UTC"]
if (!process.env.SS_DT_ZONE) {
  let falhou = 0
  for (const tz of ZONES) {
    const r = spawnSync(process.execPath, [fileURLToPath(import.meta.url)], { env: { ...process.env, TZ: tz, SS_DT_ZONE: tz }, encoding: "utf8" })
    process.stdout.write(r.stdout + r.stderr)
    if (r.status !== 0) falhou++
  }
  console.log(`ss-datetime: ${falhou ? "com erros" : "0 erros"} nos fusos ${ZONES.join(", ")}`)
  process.exit(falhou ? 1 : 0)
}

let erros = 0
const igual = (nome, obtido, esperado) => {
  if (JSON.stringify(obtido) !== JSON.stringify(esperado)) { erros++; console.log(`DIFERE [${process.env.SS_DT_ZONE}]:`, nome, "obtido", JSON.stringify(obtido), "esperado", JSON.stringify(esperado)) }
}

// O fuso pedido vale mesmo (São Paulo é -03:00 e UTC é 0).
igual("fuso", new Date(2026, 2, 5, 12).getTimezoneOffset(), process.env.SS_DT_ZONE === "UTC" ? 0 : 180)

// Máscara: só dígitos, as barras sozinhas; colar ISO ou dd/mm/aaaa.
igual("máscara 25122026", dt.ssDateMask("25122026"), "25/12/2026")
igual("máscara parcial 251", dt.ssDateMask("251"), "25/1")
igual("máscara parcial 25", dt.ssDateMask("25"), "25")
igual("máscara com letras", dt.ssDateMask("2a5/12x"), "25/12")
igual("máscara corta em 8", dt.ssDateMask("251220269"), "25/12/2026")
igual("colar ISO", dt.ssDateMask("2026-12-25"), "25/12/2026")
igual("colar dd/mm/aaaa", dt.ssDateMask("25/12/2026"), "25/12/2026")
igual("colar d/m/aaaa", dt.ssDateMask("5/3/2026"), "05/03/2026")
// Digitando ou apagando (paste: false) é só a máscara: apagar o 2 do mês não vira 01.
igual("apagar no meio", dt.ssDateMask("25/1/2026", { paste: false }), "25/12/026")
igual("ISO digitado não converte", dt.ssDateMask("2026-12-25", { paste: false }), "20/26/1225")
igual("hora apagando", dt.ssTimeMask("0:30", { paste: false }), "03:0")

// Dia e mês não trocam: 05/03/2026 é 5 de março.
igual("05/03/2026 → ISO", dt.ssDateCheck("05/03/2026"), { iso: "2026-03-05", error: null })
igual("ISO → 05/03/2026", dt.ssIsoToBr("2026-03-05"), "05/03/2026")
igual("12/01 não é 1º de dezembro", dt.ssDateCheck("12/01/2026").iso, "2026-01-12")
// Data que não existe, incompleta, vazia.
igual("29/02/2027 inválido", dt.ssDateCheck("29/02/2027"), { iso: "", error: "invalid" })
igual("29/02/2028 válido", dt.ssDateCheck("29/02/2028"), { iso: "2028-02-29", error: null })
igual("31/02/2026 inválido", dt.ssDateCheck("31/02/2026").error, "invalid")
igual("31/04 inválido", dt.ssDateCheck("31/04/2026").error, "invalid")
igual("mês 13 inválido", dt.ssDateCheck("01/13/2026").error, "invalid")
igual("dia 00 inválido", dt.ssDateCheck("00/12/2026").error, "invalid")
igual("29/02/1900 inválido", dt.ssDateCheck("29/02/1900").error, "invalid")
igual("29/02/2000 válido", dt.ssDateCheck("29/02/2000").error, null)
igual("incompleta", dt.ssDateCheck("25/12/20"), { iso: "", error: "incomplete" })
igual("vazia", dt.ssDateCheck(""), { iso: "", error: null })
// Faixa.
const faixa = { min: "2026-12-01", max: "2026-12-31" }
igual("antes do mínimo", dt.ssDateCheck("30/11/2026", faixa), { iso: "", error: "min" })
igual("no mínimo", dt.ssDateCheck("01/12/2026", faixa).iso, "2026-12-01")
igual("no máximo", dt.ssDateCheck("31/12/2026", faixa).iso, "2026-12-31")
igual("depois do máximo", dt.ssDateCheck("01/01/2027", faixa).error, "max")

// O fuso não muda a data: partes, soma de dias e de meses, dia da semana.
igual("ISO por partes", dt.ssIsoParts("2026-03-05"), { y: 2026, m: 3, d: 5 })
igual("ISO que não existe", dt.ssIsoParts("2026-02-30"), null)
igual("hoje pelo relógio local", dt.ssToday(new Date(2026, 2, 5, 23, 30)), { y: 2026, m: 3, d: 5 })
igual("hoje à 00:30", dt.ssToday(new Date(2026, 2, 5, 0, 30)), { y: 2026, m: 3, d: 5 })
igual("dia da semana 05/03/2026 (qui)", dt.ssWeekday({ y: 2026, m: 3, d: 5 }), 4)
igual("dia da semana 01/12/2026 (ter)", dt.ssWeekday({ y: 2026, m: 12, d: 1 }), 2)
igual("+1 dia na virada do ano", dt.ssAddDays({ y: 2026, m: 12, d: 31 }, 1), { y: 2027, m: 1, d: 1 })
igual("-6 dias", dt.ssAddDays({ y: 2026, m: 3, d: 5 }, -6), { y: 2026, m: 2, d: 27 })
igual("horário de verão antigo não pula dia", dt.ssAddDays({ y: 2018, m: 11, d: 3 }, 1), { y: 2018, m: 11, d: 4 })
igual("31/01 + 1 mês", dt.ssAddMonths({ y: 2028, m: 1, d: 31 }, 1), { y: 2028, m: 2, d: 29 })
igual("janeiro - 1 mês", dt.ssAddMonths({ y: 2026, m: 1, d: 15 }, -1), { y: 2025, m: 12, d: 15 })
const dez = dt.ssMonthWeeks(2026, 12)
igual("dezembro/2026 começa na terça", dez[0].map((c) => c && c.d), [null, null, 1, 2, 3, 4, 5])
igual("dezembro/2026 tem 5 semanas", dez.length, 5)
igual("fevereiro/2026 cabe em 4 semanas", dt.ssMonthWeeks(2026, 2).length, 4)

// Hora 24h.
igual("0830 → 08:30", dt.ssTimeMask("0830"), "08:30")
igual("parcial 083", dt.ssTimeMask("083"), "08:3")
igual("colar 8:30", dt.ssTimeMask("8:30"), "08:30")
igual("colar 08:30:00", dt.ssTimeMask("08:30:00"), "08:30")
igual("08:30 vale", dt.ssTimeCheck("08:30"), { value: "08:30", error: null })
igual("00:00 vale", dt.ssTimeCheck("00:00").value, "00:00")
igual("23:59 vale", dt.ssTimeCheck("23:59").value, "23:59")
igual("24:00 inválido", dt.ssTimeCheck("24:00"), { value: "", error: "invalid" })
igual("12:60 inválido", dt.ssTimeCheck("12:60").error, "invalid")
igual("08:3 incompleto", dt.ssTimeCheck("08:3"), { value: "", error: "incomplete" })
igual("hora vazia", dt.ssTimeCheck(""), { value: "", error: null })
igual("valor do servidor 08:00:00", dt.ssTimeValue("08:00:00"), "08:00")
igual("valor do servidor 8:00", dt.ssTimeValue("8:00"), "08:00")

// Cursor depois do n-ésimo dígito (apagar no meio).
igual("cursor 0", dt.ssCaretAfterDigits("25/12/2026", 0), 0)
igual("cursor depois de 2", dt.ssCaretAfterDigits("25/12/2026", 2), 2)
igual("cursor depois de 3", dt.ssCaretAfterDigits("25/12/2026", 3), 4)
igual("cursor depois de 8", dt.ssCaretAfterDigits("25/12/2026", 8), 10)

console.log(`ss-datetime [${process.env.SS_DT_ZONE}]: ${erros} erros`)
process.exit(erros ? 1 : 0)
