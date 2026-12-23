// v1.112.0: a barra do ss-morph com block: false (Ss::MorphButtonComponent(variant: :bar, block: false)) num navegador
// de verdade (Chromium do Playwright), com o CSS da gem (v19_paridade_web.css + v1970_morph_barra_web.css): o fim cabe
// inteiro ("Não deu certo" num botão "Fazer backup" saía "Não deu ce…"), e a volta ao rótulo devolve a largura medida.
// Rótulo mais longo que o fim não alarga nem encolhe. O Stimulus não entra (o Controller mínimo do ss_morph_cancel_check).
// Roda onde há o pacote playwright (o v1_112_0_web_test.rb chama quando acha; à mão, no container da suíte):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 >/dev/null && ln -s /tmp/x/node_modules /node_modules && cd /w && node rails/sample/test/js/ss_morph_fit_check.mjs'
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { dirname, join } from "node:path"
import { chromium } from "playwright"

const here = dirname(fileURLToPath(import.meta.url))
const gem = join(here, "../../../app")
const src = readFileSync(join(gem, "javascript/componentes_ui/controllers/ss_morph_controller.js"), "utf8")
  .replace(/^import .*$/gm, "")
  .replace("export default class extends Controller", "window.Morph = class extends Controller")
const css = ["v19_paridade_web.css", "v1970_morph_barra_web.css"].map((f) => readFileSync(join(gem, "assets/tailwind/componentes_ui", f), "utf8")).join("\n")

const shim = `
const ssSuccess = () => {}
const haptic = () => {}
const ssSpinAngle = () => 0
const ssCloseArc = () => {}
const ssDuration = () => 0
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

const botao = (id, label) => `
<div><span class="ss-morph-wrap is-bar is-inline"><button id="${id}" type="button" class="ss-morph is-bar" data-controller="ss-morph" data-state="idle" data-variant="bar"
  data-ss-morph-label-value="${label}" data-ss-morph-done-short-value="Pronto" data-ss-morph-failed-short-value="Não deu certo">
  <span class="ss-morph-idle"><span class="ss-morph-text">${label}</span></span>
  <span class="ss-morph-track"><span class="ss-morph-fill"></span></span>
  <span class="ss-morph-done"><svg viewBox="0 0 24 24"></svg><span class="ss-morph-done-text" data-ss-morph-target="doneText">Pronto</span></span>
  <span class="ss-morph-fail"><svg viewBox="0 0 24 24"></svg><span class="ss-morph-fail-text" data-ss-morph-target="failedText">Não deu certo</span></span>
  <span class="ss-sr" role="status" data-ss-morph-target="status"></span>
</button></span></div>`

const html = `<!doctype html><html class="ss-reduce-motion"><head><style>:root { --accent: #5a45e8; --accent-soft: #eee; --success: #0b7a53; --danger: #b8324a; --surface: #fff; }
* { transition: none !important; animation: none !important; }
${css}</style></head><body style="font: 15px sans-serif">${botao("curto", "Backup")}${botao("longo", "Atualizar o servidor agora")}
<script>${shim}\n${src}
for (const el of document.querySelectorAll("[data-controller~='ss-morph']")) new Morph(el).connect()
</script></body></html>`

const browser = await chromium.launch()
const page = await browser.newPage()
await page.setContent(html)

let casos = 0
let erros = 0
const ok = (nome, cond, extra = "") => { casos++; if (!cond) { erros++; console.log("FALHOU:", nome, extra) } }
const mede = (id) => page.evaluate((id) => {
  const el = document.getElementById(id)
  const t = el.querySelector(el.dataset.state === "ok" ? ".ss-morph-done-text" : ".ss-morph-fail-text")
  return { state: el.dataset.state, w: el.getBoundingClientRect().width, cortado: t.scrollWidth > t.clientWidth + 0.5,
    var: el.style.getPropertyValue("--ss-morph-w") }
}, id)
const api = (id, m) => page.evaluate(([id, m]) => document.getElementById(id).ssMorph[m](), [id, m])

for (const fim of ["fail", "succeed"]) {
  const antes = await mede("curto")
  await api("curto", "start")
  await api("curto", fim)
  const e = await mede("curto")
  ok(`curto ${fim}: o texto do fim cabe inteiro`, !e.cortado, JSON.stringify(e))
  if (fim === "fail") ok("curto fail: a barra alargou além da pílula", e.w > antes.w, JSON.stringify({ antes, e }))
  await page.waitForTimeout(1800)
  const volta = await mede("curto")
  ok(`curto ${fim}: volta ao rótulo na largura medida`, volta.state === "idle" && Math.abs(volta.w - antes.w) < 1, JSON.stringify({ antes, volta }))
}

const antes = await mede("longo")
await api("longo", "start")
await api("longo", "fail")
const e = await mede("longo")
ok("longo fail: cabe e não muda de largura", !e.cortado && Math.abs(e.w - antes.w) < 1, JSON.stringify({ antes, e }))
await api("longo", "cancel")
ok("longo cancel: idle", (await mede("longo")).state === "idle")

// cancel no fim alargado devolve a largura medida.
const c0 = await mede("curto")
await api("curto", "start")
await api("curto", "fail")
await api("curto", "cancel")
const c1 = await mede("curto")
ok("curto cancel no ✗: volta na largura medida", c1.state === "idle" && Math.abs(c1.w - c0.w) < 1, JSON.stringify({ c0, c1 }))

await browser.close()
console.log(`${casos} casos, ${erros} erros`)
process.exit(erros ? 1 : 0)
