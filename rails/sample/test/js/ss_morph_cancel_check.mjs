// v1.108.0: o el.ssMorph.cancel() do ss-morph (Ss::MorphButtonComponent) num navegador de verdade (Chromium do
// Playwright), no anel e na barra: de running volta à pílula na hora (data-state=idle, sem aria-busy, aria-disabled,
// --v nem .is-determinate), sem ✓/✗, som, vibração nem anúncio; o turbo:submit-end que chega depois não dá ✓; em idle
// não faz nada; em ok/error antecipa a volta (e o timer da volta não dispara depois). start/progress/succeed seguem.
// O Stimulus não entra: um Controller mínimo dá element, os targets e os values; o ✓/vibração são espiões.
// Roda onde há o pacote playwright (o v1_108_0_web_test.rb chama quando acha; à mão, no container da suíte):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 >/dev/null && ln -s /tmp/x/node_modules /node_modules && cd /w && node rails/sample/test/js/ss_morph_cancel_check.mjs'
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { dirname, join } from "node:path"
import { chromium } from "playwright"

const here = dirname(fileURLToPath(import.meta.url))
const src = readFileSync(join(here, "../../../app/javascript/componentes_ui/controllers/ss_morph_controller.js"), "utf8")
  .replace(/^import .*$/gm, "")
  .replace("export default class extends Controller", "window.Morph = class extends Controller")

const shim = `
window.calls = []
const ssSuccess = () => window.calls.push("success")
const haptic = (k) => window.calls.push("haptic:" + k)
const ssSpinAngle = () => 0
const ssCloseArc = () => window.calls.push("closeArc")
const ssDuration = (_el, _n, d) => d
class Controller {
  constructor(el) {
    this.element = el
    const kebab = (k) => k.replace(/[A-Z]/g, (m) => "-" + m.toLowerCase())
    for (const k of Object.keys(this.constructor.values || {})) {
      Object.defineProperty(this, k + "Value", { get: () => {
        const v = el.getAttribute("data-ss-morph-" + kebab(k) + "-value")
        return this.constructor.values[k] === Boolean ? v === "true" : (v || "")
      } })
    }
    for (const t of this.constructor.targets || []) {
      const cap = t[0].toUpperCase() + t.slice(1)
      Object.defineProperty(this, t + "Target", { get: () => el.querySelector("[data-ss-morph-target='" + t + "']") })
      Object.defineProperty(this, "has" + cap + "Target", { get: () => !!el.querySelector("[data-ss-morph-target='" + t + "']") })
    }
  }
}`

const botao = (id, bar) => `
<form id="f-${id}">
<button id="${id}" type="submit" class="ss-morph${bar ? " is-bar" : ""}" data-controller="ss-morph" data-state="idle"${bar ? ' data-variant="bar"' : ""}
  data-ss-morph-loading-value="Enviar: carregando" data-ss-morph-done-value="Enviar: concluído" data-ss-morph-failed-value="Enviar: falhou"
  data-ss-morph-done-short-value="Pronto" data-ss-morph-failed-short-value="Não deu certo">
  <span class="ss-morph-idle"><span class="ss-morph-text">Enviar</span></span>
  ${bar ? '<span class="ss-morph-track"><span class="ss-morph-fill"></span></span><span class="ss-morph-done"><span data-ss-morph-target="doneText">Pronto</span></span><span class="ss-morph-fail"><span data-ss-morph-target="failedText">Não deu certo</span></span>'
    : '<svg class="ss-morph-ring" viewBox="0 0 24 24"><circle class="track" cx="12" cy="12" r="9"/><circle class="bar" cx="12" cy="12" r="9"/></svg>'}
  <span class="ss-sr" role="status" data-ss-morph-target="status"></span>
</button></form>`

const html = `<!doctype html><body>${botao("ring", false)}${botao("bar", true)}
<script>${shim}\n${src}
for (const el of document.querySelectorAll("[data-controller~='ss-morph']")) new Morph(el).connect()
</script></body>`

const browser = await chromium.launch()
const page = await browser.newPage()
await page.setContent(html)

let casos = 0
let erros = 0
const ok = (nome, cond, extra = "") => { casos++; if (!cond) { erros++; console.log("FALHOU:", nome, extra) } }
const estado = (id) => page.evaluate((id) => {
  const el = document.getElementById(id)
  return { state: el.dataset.state, busy: el.getAttribute("aria-busy"), dis: el.getAttribute("aria-disabled"),
    v: el.style.getPropertyValue("--v"), det: el.classList.contains("is-determinate"),
    say: el.querySelector("[role=status]").textContent, calls: window.calls.slice() }
}, id)
const api = (id, m, arg) => page.evaluate(([id, m, arg]) => document.getElementById(id).ssMorph[m](arg), [id, m, arg])
const zera = () => page.evaluate(() => { window.calls.length = 0 })
const parado = (nome, e) => {
  ok(`${nome}: idle`, e.state === "idle", JSON.stringify(e))
  ok(`${nome}: sem aria-busy/aria-disabled`, e.busy === null && e.dis === null, JSON.stringify(e))
  ok(`${nome}: sem --v nem is-determinate`, e.v === "" && !e.det, JSON.stringify(e))
  ok(`${nome}: sem som, vibração nem anúncio`, e.calls.length === 0 && e.say === "", JSON.stringify(e))
}

for (const id of ["ring", "bar"]) {
  ok(`${id}: el.ssMorph.cancel existe`, await page.evaluate((id) => typeof document.getElementById(id).ssMorph.cancel, id) === "function")

  // idle: nada muda.
  await zera()
  await api(id, "cancel")
  parado(`${id} cancel em idle`, await estado(id))

  // running com progresso → cancel → pílula, sem resultado.
  await api(id, "start")
  await api(id, "progress", 0.4)
  let e = await estado(id)
  ok(`${id}: running com progresso`, e.state === "running" && e.busy === "true" && e.det && e.v === "0.400", JSON.stringify(e))
  await zera()
  await api(id, "cancel")
  parado(`${id} cancel em running`, await estado(id))

  // O fim do envio que chega depois do cancel não dá ✓.
  await page.evaluate((id) => document.getElementById("f-" + id).dispatchEvent(new CustomEvent("turbo:submit-end", { detail: { success: true } })), id)
  parado(`${id} submit-end depois do cancel`, await estado(id))

  // ok → cancel antecipa a volta; o timer de 1,6 s não roda depois.
  await api(id, "start")
  await api(id, "succeed")
  e = await estado(id)
  ok(`${id}: succeed dá ok com o ✓`, e.state === "ok" && e.calls.includes("success"), JSON.stringify(e))
  await zera()
  await api(id, "cancel")
  parado(`${id} cancel em ok`, await estado(id))
  await api(id, "start")
  await page.waitForTimeout(2300)
  e = await estado(id)
  ok(`${id}: a volta do ok cancelado não corta o próximo carregando`, e.state === "running", JSON.stringify(e))

  // error → cancel.
  await api(id, "fail")
  e = await estado(id)
  ok(`${id}: fail dá error com a vibração de erro`, e.state === "error" && e.calls.includes("haptic:error"), JSON.stringify(e))
  await zera()
  await api(id, "cancel")
  parado(`${id} cancel em error`, await estado(id))

  // progress fora do running segue sem efeito.
  await api(id, "progress", 0.7)
  parado(`${id} progress em idle`, await estado(id))
}

await browser.close()
console.log(`${casos} casos, ${erros} erros`)
process.exit(erros ? 1 : 0)
