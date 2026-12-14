// v1.71.0: o Ss::PeriodPickerComponent (e o min do Até do Ss::DateRangeComponent) num Chromium em en-US, contra a
// vitrine da sample rodando (Formulários › Campos). Confere: dd/mm/aaaa no visível e ISO no hidden; atalho com um
// change só e um envio; calendário do Até sem os dias antes do De (mudando o De no navegador); Até antes do De
// inválido; Tab do campo para o botão do calendário e Esc fechando.
//   BASE=http://127.0.0.1:3000 node rails/sample/test/js/ss_period_picker_check.mjs   (no container do Playwright)
import { chromium } from "playwright"

const base = process.env.BASE || "http://127.0.0.1:3000"
const browser = await chromium.launch()
const ctx = await browser.newContext({ locale: "en-US", timezoneId: "America/Sao_Paulo" })
const page = await ctx.newPage()
let casos = 0, erros = 0
const caso = (nome, esperado, obtido) => {
  casos++
  const ok = JSON.stringify(esperado) === JSON.stringify(obtido)
  if (!ok) { erros++; console.log(`FALHOU ${nome}: esperado ${JSON.stringify(esperado)}, veio ${JSON.stringify(obtido)}`) }
}
const url = `${base}/vitrine/formularios_campos?from=2026-12-01&to=2026-12-31`
await page.goto(url)
const pp = "fieldset.ss-period-picker"
caso("visível do De em dd/mm/aaaa", "01/12/2026", await page.inputValue("#vt-pp-de"))
caso("hidden do De em ISO", "2026-12-01", await page.inputValue(`${pp} input[type=hidden][name=from]`))
caso("visível sem name", null, await page.getAttribute("#vt-pp-ate", "name"))

// Atalho: um change só (sem o auto-envio, contando) e, com o auto-envio, um envio só.
await page.evaluate(() => {
  const f = document.querySelector("fieldset.ss-period-picker").closest("form")
  window.trocas = 0
  f.addEventListener("change", () => window.trocas++)
  f.dataset.actionSalva = f.dataset.action
  f.removeAttribute("data-action")
})
await page.click(`${pp} a:has-text("7 days"), ${pp} a:has-text("7 dias")`)
caso("atalho dispara um change só", 1, await page.evaluate(() => window.trocas))
const sete = await page.evaluate(() => {
  const l = [...document.querySelectorAll("fieldset.ss-period-picker a")].find((a) => /7/.test(a.textContent))
  return { from: l.dataset.from, to: l.dataset.to, cur: l.getAttribute("aria-current") }
})
caso("atalho escreve o ISO no hidden do De", sete.from, await page.inputValue(`${pp} input[type=hidden][name=from]`))
caso("atalho escreve dd/mm/aaaa no visível do Até", sete.to.split("-").reverse().join("/"), await page.inputValue("#vt-pp-ate"))
caso("atalho marcado", "true", sete.cur)

// Mudar o De no navegador: o calendário do Até desliga os dias antes dele.
await page.fill("#vt-pp-de", "")
await page.type("#vt-pp-de", "15122026")
await page.press("#vt-pp-de", "Tab")
caso("Tab sai do campo para o botão do calendário", "ss-date-btn", await page.evaluate(() => document.activeElement.className))
await page.fill("#vt-pp-ate", "")
await page.type("#vt-pp-ate", "20122026")
await page.click(`${pp} .ss-field[data-ss-period-picker-target=toField] .ss-date-btn`)
caso("calendário do Até: 14/12 desligado", true, await page.isDisabled('.ss-cal [data-iso="2026-12-14"]'))
caso("calendário do Até: 15/12 ligado", false, await page.isDisabled('.ss-cal [data-iso="2026-12-15"]'))
await page.keyboard.press("Escape")
caso("Esc fecha o calendário", "false", await page.getAttribute(`${pp} .ss-field[data-ss-period-picker-target=toField] .ss-date-btn`, "aria-expanded"))
caso("Esc devolve o foco ao botão", "ss-date-btn", await page.evaluate(() => document.activeElement.className))

// Até antes do De: inválido no visível, com o aviso.
await page.fill("#vt-pp-ate", "")
await page.type("#vt-pp-ate", "10122026")
await page.press("#vt-pp-ate", "Tab")
caso("Até antes do De: .is-invalid", true, await page.evaluate(() => document.querySelector("[data-ss-period-picker-target=toField]").classList.contains("is-invalid")))
caso("Até antes do De: aria-invalid no visível", "true", await page.getAttribute("#vt-pp-ate", "aria-invalid"))
caso("Até antes do De: aria-describedby com o erro", true, await page.evaluate(() => {
  const err = document.querySelector("[data-ss-period-picker-target=error]")
  return !!err && (document.querySelector("#vt-pp-ate").getAttribute("aria-describedby") || "").split(" ").includes(err.id)
}))
caso("Até antes do De: hidden sem a data", "", await page.inputValue(`${pp} input[type=hidden][name=to]`))
await page.fill("#vt-pp-ate", "")
await page.type("#vt-pp-ate", "31122026")
await page.press("#vt-pp-ate", "Tab")
caso("corrigido: sem aria-invalid", null, await page.getAttribute("#vt-pp-ate", "aria-invalid"))
caso("corrigido: dica própria no aria-describedby fica", "vt-dica", await page.evaluate(() => {
  const ate = document.querySelector("#vt-pp-ate")
  ate.setAttribute("aria-describedby", "vt-dica")
  ate.dispatchEvent(new Event("change", { bubbles: true }))
  return ate.getAttribute("aria-describedby")
}))

// Até invertido vindo do servidor: o min do Até já vem renderizado (= De), então a carga não muda nada nem dispara
// change: o hidden fica com o ISO do servidor (como sem JS, que marca o inverted?) e o visível inválido. Mudar o De no
// navegador troca o min e o recheck do Até confere de novo sem disparar change dele: o hidden fica vazio (só leva data
// que vale), o visível segue com a data e inválido, e o change é só o do De.
await page.addInitScript(() => {
  window.trocas = []
  document.addEventListener("change", (e) => window.trocas.push(e.target.id || e.target.name || "?"), true)
})
await page.goto(`${base}/vitrine/formularios_campos?from=2026-12-10&to=2026-12-01`)
await page.waitForTimeout(300)
caso("invertido do servidor: nenhum change na carga", [], await page.evaluate(() => window.trocas))
caso("invertido do servidor: visível com a data", "01/12/2026", await page.inputValue("#vt-pp-ate"))
caso("invertido do servidor: aria-invalid no visível", "true", await page.getAttribute("#vt-pp-ate", "aria-invalid"))
caso("invertido do servidor: hidden do Até com o ISO", "2026-12-01", await page.inputValue(`${pp} input[type=hidden][name=to]`))
caso("invertido do servidor: visível com o erro de validade", false, await page.evaluate(() => document.querySelector("#vt-pp-ate").validity.valid))
await page.evaluate(() => {
  const f = document.querySelector("fieldset.ss-period-picker").closest("form")
  f.removeAttribute("data-action")
  window.trocas = []
})
await page.fill("#vt-pp-de", "")
await page.type("#vt-pp-de", "11122026")
await page.waitForTimeout(200)
caso("De mudado: o change é só o do De", ["vt-pp-de"], await page.evaluate(() => window.trocas.filter((t) => t !== "?")))
caso("De mudado: min do Até acompanha", "2026-12-11", await page.evaluate(() =>
  document.querySelector("#vt-pp-ate").closest("[data-controller~='ss-date-field']").getAttribute("data-ss-date-field-min-value")))
caso("De mudado: visível do Até segue com a data", "01/12/2026", await page.inputValue("#vt-pp-ate"))
caso("De mudado: Até segue inválido", "true", await page.getAttribute("#vt-pp-ate", "aria-invalid"))
caso("De mudado: hidden do Até vazio", "", await page.inputValue(`${pp} input[type=hidden][name=to]`))

// Com o auto-envio: o atalho faz um envio só e o servidor recebe ISO.
await page.goto(url)
const envios = []
page.on("request", (r) => { if (["document", "fetch"].includes(r.resourceType()) && r.url().includes("formularios_campos?")) envios.push(r.url()) })
await Promise.all([page.waitForURL(/from=/), page.click(`${pp} a:has-text("Last month"), ${pp} a:has-text("Mês passado")`)])
await page.waitForTimeout(400)
caso("atalho com auto-envio: um envio", 1, envios.length)
caso("envio em ISO", true, /from=\d{4}-\d{2}-01&to=\d{4}-\d{2}-\d{2}/.test(envios[0] || ""))

// Com o auto-envio no change (como o form.ss-filters do Vendas): De depois do Até não envia (o Até fica inválido no
// mesmo change e o requestSubmit para), então a página não recarrega com o to vazio e o aviso continua na tela.
await page.goto(url)
await page.evaluate(() => document.addEventListener("change", (e) => e.target.closest("form")?.requestSubmit()))
envios.length = 0
await page.fill("#vt-pp-de", "")
await page.type("#vt-pp-de", "15012027")
await page.waitForTimeout(400)
caso("De depois do Até com auto-envio: nenhum envio", 0, envios.length)
caso("De depois do Até com auto-envio: Até inválido", "true", await page.getAttribute("#vt-pp-ate", "aria-invalid"))
caso("De depois do Até com auto-envio: validade do Até", false, await page.evaluate(() => document.querySelector("#vt-pp-ate").validity.valid))

// DateRange: mudar o De no navegador também limita o calendário do Até.
await page.goto(`${base}/vitrine/formularios_campos`)
await page.fill("#vt-periodo-de", "")
await page.type("#vt-periodo-de", "10122026")
await page.click("#vt-periodo-ate ~ .ss-date-btn")
caso("DateRange: 09/12 desligado no Até", true, await page.isDisabled('.ss-cal [data-iso="2026-12-09"]'))
caso("DateRange: 10/12 ligado no Até", false, await page.isDisabled('.ss-cal [data-iso="2026-12-10"]'))

await browser.close()
console.log(`${casos} casos, ${erros} erro(s)`)
process.exit(erros ? 1 : 0)
