// v1.87.0: o Ss::WeeklyHoursComponent num Chromium, contra a vitrine da sample rodando (Formulários › Campos).
// Confere: fechar um dia desliga os campos e mostra "Fechado"; abrir o domingo copia as faixas do sábado; adicionar e
// tirar faixa; tirar a última fecha o dia; o POST (GET da vitrine) chega no parse; sem rolagem de lado a 390 px.
//   BASE=http://127.0.0.1:3000 SHOTS=/pasta node rails/sample/test/js/ss_weekly_hours_check.mjs   (no container do Playwright)
import { chromium } from "playwright"

const base = process.env.BASE || "http://127.0.0.1:3000"
const shots = process.env.SHOTS
const browser = await chromium.launch()
let casos = 0, erros = 0
const caso = (nome, esperado, obtido) => {
  casos++
  const ok = JSON.stringify(esperado) === JSON.stringify(obtido)
  if (!ok) { erros++; console.log(`FALHOU ${nome}: esperado ${JSON.stringify(esperado)}, veio ${JSON.stringify(obtido)}`) }
}
const url = `${base}/vitrine/formularios_campos`
const wh = "#vt-horario"
const dia = (w) => `${wh} [data-wday='${w}']`

const page = await browser.newPage({ viewport: { width: 1440, height: 900 } })
await page.goto(url)
caso("JS mostra o Adicionar faixa nos dias abertos", 6, await page.locator(`${wh} .ss-weekly-hours-add:visible`).count())
caso("domingo fechado sem campos", 0, await page.locator(`${dia(0)} input[type=time]`).count())

// Abrir o domingo copia o sábado (08:00–12:00).
await page.click(`${dia(0)} .ss-switch-row`)
caso("domingo aberto com a faixa do sábado", ["08:00", "12:00"],
  await page.$$eval(`${dia(0)} input[type=time]`, (l) => l.map((i) => i.value)))
caso("nome do campo copiado", "horario[0][ranges][][start]", await page.getAttribute(`${dia(0)} input[type=time] >> nth=0`, "name"))
caso("foco no 1º campo do dia aberto", "horario[0][ranges][][start]", await page.evaluate(() => document.activeElement?.name))

// Fechar a segunda: campos desligados e escondidos, "Fechado" à vista.
await page.click(`${dia(1)} .ss-switch-row`)
caso("segunda fechada: campos disabled", [true, true, true, true],
  await page.$$eval(`${dia(1)} input[type=time]`, (l) => l.map((i) => i.disabled)))
caso("segunda fechada: Fechado visível", true, await page.isVisible(`${dia(1)} .ss-weekly-hours-closed`))

// Adicionar e tirar faixa na terça; tirar as faixas do sábado fecha o dia.
await page.click(`${dia(2)} .ss-weekly-hours-add`)
caso("terça com 3 faixas", 3, await page.locator(`${dia(2)} .ss-weekly-hours-range`).count())
caso("faixa nova com aria-label do dia", "Abre, Terça-feira", await page.getAttribute(`${dia(2)} .ss-weekly-hours-range >> nth=2 >> input >> nth=0`, "aria-label"))
await page.fill(`${dia(2)} .ss-weekly-hours-range >> nth=2 >> input >> nth=0`, "19:00")
await page.fill(`${dia(2)} .ss-weekly-hours-range >> nth=2 >> input >> nth=1`, "22:00")
await page.click(`${dia(6)} .ss-weekly-hours-remove`)
caso("sábado fechou ao tirar a última faixa", false, await page.isChecked(`${dia(6)} input[role=switch]`))
caso("foco volta à chave do sábado", "switch", await page.evaluate(() => document.activeElement?.getAttribute("role")))

if (shots) { await page.waitForTimeout(1000); await page.locator(wh).screenshot({ path: `${shots}/wh-1440.png` }) }

// Enviar: o parse lê o que foi marcado.
await page.click(`${wh} ~ button[type=submit], form:has(${wh}) button[type=submit]`)
await page.waitForLoadState()
const chegou = JSON.parse(await page.textContent("form:has(#vt-horario) code"))
caso("POST: segunda fechada", [], chegou["1"])
caso("POST: domingo com a faixa copiada", [{ start: "08:00", end: "12:00" }], chegou["0"])
caso("POST: terça com a faixa nova", { start: "19:00", end: "22:00" }, chegou["2"][2])
caso("POST: sábado fechado", [], chegou["6"])

// Celular: sem rolagem de lado, dia empilhado.
const cel = await browser.newPage({ viewport: { width: 390, height: 844 } })
await cel.goto(url)
caso("390 px sem rolagem de lado", true, await cel.evaluate(() => document.documentElement.scrollWidth <= 390))
const [nome, faixa] = await Promise.all([cel.locator(`${dia(1)} .ss-weekly-hours-name`).boundingBox(), cel.locator(`${dia(1)} .ss-weekly-hours-range >> nth=0`).boundingBox()])
caso("390 px: faixas embaixo do nome", true, faixa.y > nome.y + nome.height - 1)
if (shots) {
  await cel.locator(wh).screenshot({ path: `${shots}/wh-390.png` })
  await cel.emulateMedia({ colorScheme: "dark" })
  await cel.evaluate(() => document.documentElement.setAttribute("data-theme", "dark"))
  await cel.waitForTimeout(500)
  await cel.locator(wh).screenshot({ path: `${shots}/wh-390-escuro.png` })
}

await browser.close()
console.log(`${casos} casos, ${erros} falhas`)
process.exit(erros ? 1 : 0)
