// v1.111.0: o select: true do Ss::SnapCarouselComponent (ss_carousel_controller.js + v19_paridade_web.css) num navegador
// de verdade (Chromium do Playwright) com o Stimulus de verdade: o rádio do slide do meio fica marcado ao abrir, ao
// clicar num vizinho (que só vem para o meio), pelas setas, por ← → na faixa e pelas setas do grupo de rádios; o
// formulário manda o valor do slide do meio; sem select, nada muda (o clique marca o rádio do vizinho e o carrossel não
// anda); com Reduzir movimento o vizinho vem direto.
// Roda onde há os pacotes playwright e @hotwired/stimulus (o v1_111_0_web_test.rb chama quando acha; à mão):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 @hotwired/stimulus@3 >/dev/null &&
//     ln -s /tmp/x/node_modules /node_modules && cd /w && node rails/sample/test/js/ss_carousel_select_check.mjs'
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { dirname, join } from "node:path"
import { createRequire } from "node:module"
import { chromium } from "playwright"

const here = dirname(fileURLToPath(import.meta.url))
const controllers = join(here, "../../../app/javascript/componentes_ui/controllers")
const tw = join(here, "../../../app/assets/tailwind/componentes_ui")
const css = readFileSync(join(tw, "v19_paridade_web.css"), "utf8")
const require = createRequire(join(process.cwd(), "x.js"))
const pkg = (name) => dirname(require.resolve(`${name}/package.json`))
const stimulusJs = readFileSync(join(pkg("@hotwired/stimulus"), "dist/stimulus.js"), "utf8")

const BASE = "http://ss-carousel-select.test"
const PLANOS = ["pro|mensal", "pro|anual", "max|mensal", "max|anual"]
const slide = (v, i) => `<div class="ss-carousel-slide" role="group" aria-roledescription="item" aria-label="Item ${i + 1} de 4"
  data-ss-carousel-target="slide"${i === 0 ? ' data-current=""' : ""}><label class="ss-option-card" id="c${i}"
  style="display:flex;gap:8px;padding:16px;border:1px solid #ccc;border-radius:12px;background:#fff">
  <input type="radio" name="opcao" value="${v}"${i === 0 ? " checked" : ""}><span>${v}</span></label></div>`
const carrossel = (select) => `<section class="ss-carousel ss-carousel--depth" style="--ss-carousel-h:auto;--ss-carousel-peek:78%"
  data-controller="ss-carousel" data-ss-carousel-index-value="0" data-ss-carousel-of-value="%{n} de %{total}"${select ? ' data-ss-carousel-select-value="true"' : ""}>
  <div class="ss-carousel-track" tabindex="0" data-ss-carousel-target="track"
    data-action="scroll->ss-carousel#scrolled keydown->ss-carousel#key${select ? " click->ss-carousel#pick change->ss-carousel#picked" : ""}">
  ${PLANOS.map(slide).join("")}</div>
  <div class="ss-carousel-foot"><button type="button" id="prev" class="ss-carousel-arrow" data-action="ss-carousel#prev" data-ss-carousel-target="prev">‹</button>
  <span class="ss-carousel-dots" data-ss-carousel-target="dots">${PLANOS.map((_, i) => `<i${i === 0 ? ' data-current=""' : ""}></i>`).join("")}</span>
  <button type="button" id="next" class="ss-carousel-arrow" data-action="ss-carousel#next" data-ss-carousel-target="next">›</button></div></section>`
const pagina = (select) => `<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<style>:root { --ss-dur-indicator: .3s; --ss-dur-short: .18s; --accent: #5a45e8; --muted: #888; --field: #eee; } body { margin: 0; font: 14px sans-serif; }
${css}</style>
<script type="importmap">{"imports":{"@hotwired/stimulus":"/js/stimulus.js","componentes_ui/controllers/":"/c/"}}</script>
<script type="module">
  import { Application } from "@hotwired/stimulus"
  import Carousel from "componentes_ui/controllers/ss_carousel_controller.js"
  window.trocas = 0
  document.addEventListener("change", () => window.trocas++)
  Application.start().register("ss-carousel", Carousel)
  setTimeout(() => { window.ready = true }, 100)
</script></head><body><form id="f" style="width:560px;margin:24px auto"><div role="radiogroup" aria-label="Plano e ciclo">${carrossel(select)}</div></form></body></html>`

let erros = 0
const ok = (nome, cond, extra = "") => { if (!cond) { erros++; console.log("FALHOU:", nome, extra) } else console.log("ok:", nome) }

const browser = await chromium.launch()

async function abre(select = true, opts = {}) {
  const ctx = await browser.newContext({ viewport: { width: 640, height: 500 }, ...opts })
  const page = await ctx.newPage()
  if (process.env.DEBUG) { page.on("console", (m) => console.log("console:", m.text())); page.on("pageerror", (e) => console.log("pageerror:", e.message)) }
  await page.route(`${BASE}/**`, async (route) => {
    const path = new URL(route.request().url()).pathname
    if (path === "/js/stimulus.js") return route.fulfill({ contentType: "text/javascript", body: stimulusJs })
    if (path.startsWith("/c/")) {
      const file = path.slice(3).replace(/(\.js)?$/, ".js")
      return route.fulfill({ contentType: "text/javascript", body: readFileSync(join(controllers, file), "utf8") })
    }
    return route.fulfill({ contentType: "text/html; charset=utf-8", body: pagina(select) })
  })
  await page.goto(`${BASE}/`)
  await page.waitForFunction(() => window.ready)
  await page.waitForTimeout(150)
  return { page, ctx }
}

const estado = (page) => page.evaluate(() => ({
  meio: [...document.querySelectorAll(".ss-carousel-slide")].findIndex((s) => s.hasAttribute("data-current")),
  marcado: new FormData(document.getElementById("f")).get("opcao"),
}))
const assenta = (page) => page.waitForTimeout(700)

// Clica na parte do vizinho i que aparece (fora da área em que o do meio o cobre).
async function clicaVizinho(page, i, meio) {
  const v = await page.locator(`#c${i}`).boundingBox()
  const m = await page.locator(`#c${meio}`).boundingBox()
  const t = await page.locator(".ss-carousel-track").boundingBox() // a faixa corta o vizinho
  const x = i > meio ? (m.x + m.width + Math.min(v.x + v.width, t.x + t.width)) / 2 : (Math.max(v.x, t.x) + m.x) / 2
  await page.mouse.click(x, v.y + v.height / 2)
}

{
  const { page, ctx } = await abre()
  let e = await estado(page)
  ok("1. abre com o primeiro no meio e marcado", e.meio === 0 && e.marcado === "pro|mensal", JSON.stringify(e))
  await clicaVizinho(page, 1, 0)
  await page.waitForTimeout(30)
  e = await estado(page)
  ok("2a. o clique no vizinho não marca o rádio dele antes de chegar ao meio", e.marcado === "pro|mensal" || e.meio === 1, JSON.stringify(e))
  await assenta(page)
  e = await estado(page)
  ok("2b. o vizinho vem para o meio e fica marcado", e.meio === 1 && e.marcado === "pro|anual", JSON.stringify(e))
  await page.click("#next")
  await assenta(page)
  e = await estado(page)
  ok("3. a seta Próximo anda e marca", e.meio === 2 && e.marcado === "max|mensal", JSON.stringify(e))
  await page.focus(".ss-carousel-track")
  await page.keyboard.press("ArrowLeft")
  await assenta(page)
  e = await estado(page)
  ok("4. ← na faixa anda e marca", e.meio === 1 && e.marcado === "pro|anual", JSON.stringify(e))
  await page.keyboard.press("Tab")
  const foco = await page.evaluate(() => document.activeElement?.value)
  ok("5a. o Tab chega ao rádio do meio", foco === "pro|anual", foco)
  await page.keyboard.press("ArrowRight")
  await assenta(page)
  e = await estado(page)
  ok("5b. a seta do grupo de rádios marca o vizinho e o traz para o meio", e.meio === 2 && e.marcado === "max|mensal", JSON.stringify(e))
  // Rolar com o dedo/trackpad: o que para no meio fica marcado.
  await page.evaluate(() => {
    const t = document.querySelector(".ss-carousel-track"), s = document.querySelectorAll(".ss-carousel-slide")[3]
    t.scrollTo({ left: s.offsetLeft + s.offsetWidth / 2 - t.clientWidth / 2, behavior: "auto" })
  })
  await assenta(page)
  e = await estado(page)
  ok("6. rolar até o último marca o último (o formulário manda o do meio)", e.meio === 3 && e.marcado === "max|anual", JSON.stringify(e))
  await ctx.close()
}

{
  const { page, ctx } = await abre(false)
  await clicaVizinho(page, 1, 0)
  await assenta(page)
  const e = await estado(page)
  ok("7. sem select nada muda: o clique marca o vizinho e o carrossel não anda", e.meio === 0 && e.marcado === "pro|anual", JSON.stringify(e))
  await ctx.close()
}

{
  const { page, ctx } = await abre(true, { reducedMotion: "reduce" })
  await clicaVizinho(page, 1, 0)
  await page.waitForTimeout(80)
  const e = await estado(page)
  ok("8. Reduzir movimento: o vizinho vem direto e fica marcado", e.meio === 1 && e.marcado === "pro|anual", JSON.stringify(e))
  await ctx.close()
}

await browser.close()
if (erros) { console.log(`${erros} falha(s)`); process.exit(1) }
console.log("ss_carousel_select_check: tudo certo")
