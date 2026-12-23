// v1.107.0: a busca pela lupa num <form> GET (Ss::FilterInputComponent(collapsible: true, name:), Stimulus
// ss-search-toggle com submit) e o "/" da moldura (ss-shell#slash) abrindo a lupa fechada, num navegador de verdade
// (Chromium do Playwright) com o Stimulus de verdade: Enter envia o formulário; Esc com texto limpa e fica aberta (e só
// envia se o campo nasceu com valor); Esc vazio fecha e devolve o foco à lupa; sair vazio fecha; "/" abre e foca.
// Roda onde há os pacotes playwright e @hotwired/stimulus (o v1_107_0_web_test.rb chama quando acha; à mão):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 @hotwired/stimulus@3 >/dev/null &&
//     ln -s /tmp/x/node_modules /node_modules && cd /w && node rails/sample/test/js/ss_search_toggle_check.mjs'
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { dirname, join } from "node:path"
import { createRequire } from "node:module"
import { chromium } from "playwright"

const here = dirname(fileURLToPath(import.meta.url))
const controllers = join(here, "../../../app/javascript/componentes_ui/controllers")
const tw = join(here, "../../../app/assets/tailwind/componentes_ui")
const css = readFileSync(join(tw, "v11010_busca_lupa_web.css"), "utf8").replace(/@layer components \{([\s\S]*)\}\s*$/, "$1")
const require = createRequire(join(process.cwd(), "x.js"))
const pkg = (name) => dirname(require.resolve(`${name}/package.json`))
const stimulusJs = readFileSync(join(pkg("@hotwired/stimulus"), "dist/stimulus.js"), "utf8")

const BASE = "http://ss-search-toggle.test"
const busca = (id, value) => `<form id="f-${id}" action="/conversas" method="get" onsubmit="event.preventDefault(); window.envios.push('${id}:' + new FormData(this).get('q'))">
  <input type="hidden" name="aba" value="abertas">
  <div class="ss-search ss-filter-input is-collapsible" role="search" data-controller="ss-search-toggle"
       data-action="focusout->ss-search-toggle#blur" data-state="${value ? "open" : "closed"}" data-align="end"
       data-ss-search-toggle-submit-value="true" ${id === "a" ? "data-ss-search" : ""}>
    <button class="ss-search-lupa" type="button" aria-label="Buscar conversa" aria-controls="${id}" aria-expanded="${!!value}"
            ${value ? 'tabindex="-1"' : ""} data-ss-search-toggle-target="button" data-action="ss-search-toggle#open">L</button>
    <label for="${id}" class="ss-sr">Buscar conversa</label>
    <input type="search" id="${id}" ${value ? `value="${value}"` : ""} placeholder="Nome ou telefone" autocomplete="off" name="q"
           data-ss-search-toggle-target="input" data-action="keydown.esc->ss-search-toggle#esc">
  </div></form>`
const page0 = `<!doctype html><html lang="pt-BR"><head><meta charset="utf-8">
<style>:root { --ss-dur-medium: .2s; --ss-dur-short: .1s; --ss-control-h: 40px; --ss-ease-standard: ease; }
body { margin: 0; font: 14px sans-serif; } form { display: flex; width: 320px; margin: 8px; }
.ss-search { display: flex; align-items: center; block-size: var(--ss-control-h); border: 1px solid #999; }
.ss-search > input { flex: 1; border: 0; } .ss-sr { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); }
${css}</style>
<script type="importmap">{"imports":{"@hotwired/stimulus":"/js/stimulus.js","componentes_ui/controllers/":"/c/"}}</script>
<script type="module">
  import { Application } from "@hotwired/stimulus"
  import Toggle from "componentes_ui/controllers/ss_search_toggle_controller.js"
  import Shell from "componentes_ui/controllers/ss_shell_controller.js"
  window.envios = []
  const app = Application.start()
  app.register("ss-search-toggle", Toggle)
  app.register("ss-shell", Shell)
  setTimeout(() => { window.ready = true }, 50)
</script></head><body>
<div data-controller="ss-shell" data-action="keydown@window->ss-shell#slash">
  <button id="fora">fora</button>
  ${busca("a", "")}
  ${busca("b", "ana")}
</div></body></html>`

let erros = 0
const ok = (nome, cond, extra = "") => { if (!cond) { erros++; console.log("FALHOU:", nome, extra) } }

const browser = await chromium.launch()
async function abre(opts = {}) {
  const ctx = await browser.newContext({ viewport: { width: 1280, height: 800 }, ...opts })
  const page = await ctx.newPage()
  if (process.env.DEBUG) { page.on("console", (m) => console.log("console:", m.text())); page.on("pageerror", (e) => console.log("pageerror:", e.message)) }
  await page.route(`${BASE}/**`, async (route) => {
    const path = new URL(route.request().url()).pathname
    if (path === "/js/stimulus.js") return route.fulfill({ contentType: "text/javascript", body: stimulusJs })
    if (path.startsWith("/c/")) {
      const file = path.slice(3).replace(/(\.js)?$/, ".js")
      return route.fulfill({ contentType: "text/javascript", body: readFileSync(join(controllers, file), "utf8") })
    }
    return route.fulfill({ contentType: "text/html; charset=utf-8", body: page0 })
  })
  await page.goto(`${BASE}/`)
  await page.waitForFunction(() => window.ready)
  return { page, ctx }
}
const estado = (page, id) => page.evaluate((i) => document.getElementById(i).closest(".is-collapsible").dataset.state, id)
const foco = (page) => page.evaluate(() => document.activeElement?.id || document.activeElement?.className || "")
const envios = (page) => page.evaluate(() => window.envios)

// 1. "/" fora de campo abre a lupa fechada e põe o foco no campo.
{
  const { page, ctx } = await abre()
  ok("fechada no começo", (await estado(page, "a")) === "closed")
  await page.locator("#fora").focus()
  await page.keyboard.press("/")
  ok("/ abriu", (await estado(page, "a")) === "open", await estado(page, "a"))
  ok("/ pôs o foco no campo", (await foco(page)) === "a", await foco(page))
  ok("aria-expanded=true", (await page.getAttribute("#f-a .ss-search-lupa", "aria-expanded")) === "true")
  ok("o / não foi digitado", (await page.inputValue("#a")) === "")

  // 2. Enter envia o formulário nativo com o q.
  await page.keyboard.type("ana")
  await page.keyboard.press("Enter")
  ok("Enter envia", JSON.stringify(await envios(page)) === JSON.stringify(["a:ana"]), JSON.stringify(await envios(page)))

  // 3. Esc com texto (campo nasceu vazio): limpa, fica aberta, não envia.
  await page.keyboard.press("Escape")
  ok("Esc limpou", (await page.inputValue("#a")) === "")
  ok("Esc com texto fica aberta", (await estado(page, "a")) === "open")
  ok("Esc com texto mantém o foco", (await foco(page)) === "a", await foco(page))
  ok("nasceu vazio: não envia", (await envios(page)).length === 1, JSON.stringify(await envios(page)))

  // 4. Esc vazio: fecha e devolve o foco à lupa.
  await page.keyboard.press("Escape")
  ok("Esc vazio fecha", (await estado(page, "a")) === "closed")
  ok("foco na lupa", (await foco(page)) === "ss-search-lupa", await foco(page))
  ok("aria-expanded=false", (await page.getAttribute("#f-a .ss-search-lupa", "aria-expanded")) === "false")

  // 5. Enter na lupa abre; sair do foco vazia fecha.
  await page.keyboard.press("Enter")
  ok("Enter na lupa abre", (await estado(page, "a")) === "open")
  await page.locator("#fora").focus()
  ok("sair vazia fecha", (await estado(page, "a")) === "closed")
  await ctx.close()
}

// 6. Campo que nasceu com valor (o q do servidor): Esc limpa e envia, para a lista voltar inteira.
{
  const { page, ctx } = await abre()
  ok("com valor nasce aberta", (await estado(page, "b")) === "open")
  await page.locator("#b").focus()
  await page.keyboard.press("Escape")
  ok("Esc limpou", (await page.inputValue("#b")) === "")
  ok("Esc enviou o q vazio", JSON.stringify(await envios(page)) === JSON.stringify(["b:"]), JSON.stringify(await envios(page)))
  ok("fica aberta", (await estado(page, "b")) === "open")
  // com texto, sair do foco não fecha
  await page.keyboard.type("jo")
  await page.locator("#fora").focus()
  ok("com texto fica aberta", (await estado(page, "b")) === "open")
  await ctx.close()
}

// 7. Reduzir movimento: abre sem transição.
{
  const { page, ctx } = await abre({ reducedMotion: "reduce" })
  await page.locator("#f-a .ss-search-lupa").click()
  const t = await page.evaluate(() => getComputedStyle(document.querySelector("#f-a .is-collapsible")).transitionDuration)
  ok("sem transição", t.split(",").every((d) => d.trim() === "0s"), t)
  await ctx.close()
}

await browser.close()
if (erros) { console.log(`${erros} falha(s)`); process.exit(1) }
console.log("ss_search_toggle_check: ok")
