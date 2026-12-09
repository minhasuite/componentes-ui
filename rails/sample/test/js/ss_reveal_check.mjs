// v1.31.0: o ss-reveal num navegador de verdade (Chromium do Playwright): o comportamento de antes (uma fonte, só
// hidden), várias fontes com data-ss-reveal-when e o desligar dos campos escondidos (disable), inclusive um ss-reveal
// dentro de outro. O Stimulus não entra: um Controller mínimo dá element, sourceTargets e os values.
// Roda onde há o pacote playwright (o v1_31_0_web_test.rb chama quando acha; à mão, no container da suíte):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 >/dev/null && ln -s /tmp/x/node_modules /node_modules && cd /w && node rails/sample/test/js/ss_reveal_check.mjs'
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { dirname, join } from "node:path"
import { chromium } from "playwright"

const here = dirname(fileURLToPath(import.meta.url))
const src = readFileSync(join(here, "../../../app/javascript/componentes_ui/controllers/ss_reveal_controller.js"), "utf8")
  .replace(/^import .*$/m, "")
  .replace("export default class extends Controller", "window.Reveal = class extends Controller")

const shim = `
class Controller {
  constructor(el) {
    this.element = el
    for (const k of Object.keys(this.constructor.values || {}))
      Object.defineProperty(this, k + "Value", { get: () => el.getAttribute("data-ss-reveal-" + k + "-value") === "true" })
  }
  get sourceTargets() { return [...this.element.querySelectorAll("[data-ss-reveal-target~='source']")] }
}`

const html = `<!doctype html><body>
<div id="old" data-controller="ss-reveal">
  <select id="old-src" data-ss-reveal-target="source"><option>a</option><option>b</option></select>
  <div id="old-a" data-ss-reveal-for="a"><input id="old-a-in" name="x"></div>
  <div id="old-b" data-ss-reveal-for="b c"><input id="old-b-in" name="y"></div>
</div>
<form id="novo" data-controller="ss-reveal" data-ss-reveal-disable-value="true">
  <select id="metric" data-ss-reveal-target="source" data-ss-reveal-name="metric"><option>on_time</option><option>avg</option></select>
  <select id="flow" data-ss-reveal-target="source" data-ss-reveal-name="flow"><option value="">—</option><option>pipe:1</option><option>pipe:2</option><option>process:9</option></select>
  <div id="pct" data-ss-reveal-when="metric=on_time"><input id="pct-in" name="pct" required></div>
  <div id="ph1" data-ss-reveal-when="metric=avg flow=pipe:1"><select id="ph1-in" name="phase"><option value="">ponta</option><option>a</option></select></div>
  <div id="ph2" data-ss-reveal-when="metric=avg flow=pipe:2"><select id="ph2-in" name="phase"><option value="">ponta</option><option>b</option></select></div>
  <div id="cheio" data-ss-reveal-when="flow!="><input id="cheio-in" name="z"><input id="nasceu" name="w" disabled></div>
  <div id="naoproc" data-ss-reveal-when="flow!=process:9|"><input id="naoproc-in" name="np"></div>
  <div id="fora" data-ss-reveal-when="metric=avg">
    <div data-controller="ss-reveal" id="dentro" data-ss-reveal-disable-value="true">
      <select id="dentro-src" data-ss-reveal-target="source"><option>s</option><option>t</option></select>
      <div id="dentro-t" data-ss-reveal-for="t"><input id="dentro-t-in" name="t"></div>
    </div>
  </div>
</form>
<form id="fixo" data-controller="ss-reveal" data-ss-reveal-disable-value="true">
  <input type="hidden" data-ss-reveal-target="source" data-ss-reveal-name="flow" value="pipe:2">
  <select id="fixo-metric" data-ss-reveal-target="source" data-ss-reveal-name="metric"><option>on_time</option><option>avg</option></select>
  <div id="fixo-ph" data-ss-reveal-when="metric=avg flow=pipe:2"><select id="fixo-ph-in" name="phase"></select></div>
</form>
<script>${shim}\n${src}
window.ctl = {}
for (const el of document.querySelectorAll("[data-controller~='ss-reveal']")) { const c = new Reveal(el); window.ctl[el.id] = c; c.connect() }
window.set = (id, v, ctlId) => { document.getElementById(id).value = v; window.ctl[ctlId].update() }
</script></body>`

const browser = await chromium.launch()
const page = await browser.newPage()
await page.setContent(html)
let erros = 0
let casos = 0
const st = (id) => page.evaluate((i) => { const e = document.getElementById(i); return { hidden: e.closest("[hidden]") !== null, disabled: e.disabled } }, id)
const check = async (nome, id, want) => {
  casos++
  const got = await st(id)
  for (const k of Object.keys(want)) if (got[k] !== want[k]) { erros++; console.log(`FALHOU ${nome}: ${id}.${k} = ${got[k]}, esperado ${want[k]}`) }
}
const set = (id, v, c) => page.evaluate(([i, val, ctlId]) => window.set(i, val, ctlId), [id, v, c])
const post = (form) => page.evaluate((f) => [...new FormData(document.getElementById(f)).keys()].join(","), form)

// 1. Sem os atributos novos: igual à v1.4.1 (só hidden, o campo escondido continua ligado).
await check("antigo a", "old-a-in", { hidden: false, disabled: false })
await check("antigo b", "old-b-in", { hidden: true, disabled: false })
await set("old-src", "b", "old")
await check("antigo troca a", "old-a-in", { hidden: true, disabled: false })
await check("antigo troca b", "old-b-in", { hidden: false, disabled: false })

// 2. Várias fontes + disable.
await check("pct visível", "pct-in", { hidden: false, disabled: false })
await check("fase 1 some", "ph1-in", { hidden: true, disabled: true })
await check("cheio some sem fluxo", "cheio-in", { hidden: true, disabled: true })
await check("nasceu disabled", "nasceu", { disabled: true })
await check("dentro some com o de fora", "dentro-t-in", { hidden: true })
casos++; if ((await post("novo")) !== "pct") { erros++; console.log("FALHOU POST inicial:", await post("novo")) }
await set("metric", "avg", "novo")
await set("flow", "pipe:1", "novo")
await check("pct some", "pct-in", { hidden: true, disabled: true })
await check("fase 1 aparece", "ph1-in", { hidden: false, disabled: false })
await check("fase 2 some", "ph2-in", { hidden: true, disabled: true })
await check("cheio aparece", "cheio-in", { hidden: false, disabled: false })
await check("nasceu continua disabled", "nasceu", { disabled: true })
await check("não processo", "naoproc-in", { hidden: false, disabled: false })
casos++; if ((await post("novo")) !== "phase,z,np") { erros++; console.log("FALHOU POST avg+pipe:1:", await post("novo")) }
await set("flow", "pipe:2", "novo")
await check("fase 1 some ao trocar", "ph1-in", { hidden: true, disabled: true })
await check("fase 2 aparece", "ph2-in", { hidden: false, disabled: false })
await set("flow", "process:9", "novo")
await check("sem fase com processo", "ph2-in", { hidden: true, disabled: true })
await check("!= com lista", "naoproc-in", { hidden: true, disabled: true })

// 3. ss-reveal dentro de outro: o de dentro escondeu (t não escolhido); o de fora mostrar não religa.
await check("dentro: escondido pelo de dentro", "dentro-t-in", { hidden: true, disabled: true })
await set("dentro-src", "t", "dentro")
await check("dentro: mostrado", "dentro-t-in", { hidden: false, disabled: false })
await set("metric", "on_time", "novo")
await check("de fora esconde o de dentro", "dentro-t-in", { hidden: true, disabled: true })
await set("dentro-src", "s", "dentro")
await set("metric", "avg", "novo")
await check("de fora mostra, o de dentro segue escondido", "dentro-t-in", { hidden: true, disabled: true })

// 4. Fonte fixa (input hidden).
await check("fixo on_time", "fixo-ph-in", { hidden: true, disabled: true })
await set("fixo-metric", "avg", "fixo")
await check("fixo avg", "fixo-ph-in", { hidden: false, disabled: false })

await browser.close()
console.log(`${casos} casos, ${erros} erros`)
process.exit(erros ? 1 : 0)
