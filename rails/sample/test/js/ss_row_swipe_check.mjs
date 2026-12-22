// v1.85.0: arrastar a linha e mostrar as ações (ss_row_swipe_controller.js + v1850_row_swipe_web.css) num navegador
// de verdade (Chromium do Playwright, toque pelo CDP) com o Stimulus de verdade: no toque a linha abre da metade em
// diante e volta antes, passar da largura aberta é elástico e não clica, tocar fora/na linha/rolar/abrir outra fecha,
// tocar no botão aciona, arraste vertical não abre, Tab abre, dentro de tr não liga, Reduzir movimento sem transição e,
// com o mouse, nada muda (hover do v18_web.css).
// Roda onde há os pacotes playwright e @hotwired/stimulus (o v1_85_0_web_test.rb chama quando acha; à mão):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 @hotwired/stimulus@3 >/dev/null &&
//     ln -s /tmp/x/node_modules /node_modules && cd /w && node rails/sample/test/js/ss_row_swipe_check.mjs'
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { dirname, join } from "node:path"
import { createRequire } from "node:module"
import { chromium } from "playwright"

const here = dirname(fileURLToPath(import.meta.url))
const controllers = join(here, "../../../app/javascript/componentes_ui/controllers")
const tw = join(here, "../../../app/assets/tailwind/componentes_ui")
const css = readFileSync(join(tw, "v18_web.css"), "utf8") + readFileSync(join(tw, "v1850_row_swipe_web.css"), "utf8")
const require = createRequire(join(process.cwd(), "x.js"))
const pkg = (name) => dirname(require.resolve(`${name}/package.json`))
const stimulusJs = readFileSync(join(pkg("@hotwired/stimulus"), "dist/stimulus.js"), "utf8")

const BASE = "http://ss-row-swipe.test"
const acoes = (n) => `<div class="ss-row-actions is-reveal is-swipe" data-controller="ss-row-swipe">
  <form class="ss-row-actions-form"><button type="button" class="ss-btn ss-btn-ghost ss-btn-sm" onclick="window.cliques.push('arquivar-${n}')"><svg class="ss-row-swipe-icon"></svg>Arquivar</button></form>
  <form class="ss-row-actions-form"><button type="button" class="ss-btn ss-btn-danger ss-btn-sm" onclick="window.cliques.push('apagar-${n}')"><svg class="ss-row-swipe-icon"></svg>Apagar</button></form></div>`
const page0 = `<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<style>:root { --ss-dur-medium: .28s; --ss-dur-short: .18s; --accent-solid: #5a45e8; --danger: #b8324a; --surface: #fff; font-size: 16px; }
body { margin: 0; font: 14px sans-serif; } .lista { overflow: hidden; }
.ss-item { display: flex; align-items: center; gap: 12px; height: 64px; padding: 0 16px; background: #fff; border-bottom: 1px solid #eee; }
.ss-item-main { flex: 1; } .ss-btn { min-height: 32px; } .fim { height: 1600px; }
${css}</style>
<script type="importmap">{"imports":{"@hotwired/stimulus":"/js/stimulus.js","componentes_ui/controllers/":"/c/"}}</script>
<script type="module">
  import { Application } from "@hotwired/stimulus"
  import Swipe from "componentes_ui/controllers/ss_row_swipe_controller.js"
  window.cliques = []
  const app = Application.start()
  app.register("ss-row-swipe", Swipe)
  setTimeout(() => { window.ready = true }, 50)
</script></head><body><h1 id="fora" style="height:80px;margin:0">Lançamentos</h1>
<div class="lista">
  <div class="ss-item" id="l1" onclick="window.cliques.push('linha-1')"><span class="ss-item-main">Mercado</span>${acoes(1)}</div>
  <div class="ss-item" id="l2"><span class="ss-item-main">Luz</span>${acoes(2)}</div>
</div>
<table><tbody><tr id="tr1"><td>Tabela</td><td>${acoes(3)}</td></tr></tbody></table>
<div class="fim"></div>
</body></html>`

let erros = 0
const ok = (nome, cond, extra = "") => { if (!cond) { erros++; console.log("FALHOU:", nome, extra) } }

const browser = await chromium.launch()

async function abre(opts = {}) {
  const ctx = await browser.newContext({ viewport: { width: 390, height: 800 }, ...opts })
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
  const cdp = await ctx.newCDPSession(page)
  return { page, ctx, cdp }
}

const toque = (cdp, type, x, y) => cdp.send("Input.dispatchTouchEvent", { type, touchPoints: type === "touchEnd" ? [] : [{ x, y }] })
async function arrasta(page, cdp, id, dx, { dy = 0, solta = true } = {}) {
  const b = await page.locator(`#${id}`).boundingBox()
  const x0 = b.x + b.width - 120, y0 = b.y + b.height / 2
  await toque(cdp, "touchStart", x0, y0)
  for (let i = 1; i <= 12; i++) await toque(cdp, "touchMove", x0 + (dx * i) / 12, y0 + (dy * i) / 12)
  if (solta) await toque(cdp, "touchEnd")
}
async function tocaEm(page, cdp, sel) {
  const b = await page.locator(sel).first().boundingBox()
  await toque(cdp, "touchStart", b.x + b.width / 2, b.y + b.height / 2)
  await toque(cdp, "touchEnd")
}
const tx = (page, id) => page.evaluate((i) => {
  const t = getComputedStyle(document.getElementById(i)).translate
  return t === "none" ? 0 : parseFloat(t)
}, id)
const largura = (page, id) => page.evaluate((i) => document.querySelector(`#${i} .ss-row-actions`).getBoundingClientRect().width, id)
const settle = (page, ms = 450) => page.waitForTimeout(ms)
const cliques = (page) => page.evaluate(() => window.cliques.slice())

// 1. Toque: a linha é marcada, ações atrás (largura 0); soltar antes da metade volta; da metade abre e para aberta.
{
  const { page, ctx, cdp } = await abre({ hasTouch: true, isMobile: true })
  ok("linha marcada", await page.evaluate(() => document.getElementById("l1").hasAttribute("data-ss-swipe-row")))
  ok("tr não liga", !(await page.evaluate(() => document.getElementById("tr1").hasAttribute("data-ss-swipe-row") ||
    !!document.querySelector("#tr1 [data-ss-swipe-row]"))))
  ok("em repouso sem largura", (await largura(page, "l1")) === 0)
  ok("em repouso translate none", await page.evaluate(() => getComputedStyle(document.getElementById("l1")).translate === "none"))

  await arrasta(page, cdp, "l1", -60)
  await settle(page)
  ok("antes da metade volta", (await tx(page, "l1")) === 0, String(await tx(page, "l1")))

  await arrasta(page, cdp, "l1", -110)
  await settle(page)
  ok("da metade abre em -160", Math.abs((await tx(page, "l1")) + 160) < 1, String(await tx(page, "l1")))
  ok("botões com 160 px", Math.abs((await largura(page, "l1")) - 160) < 1, String(await largura(page, "l1")))
  ok("aberta não clicou nada", (await cliques(page)).length === 0, JSON.stringify(await cliques(page)))
  const cores = await page.evaluate(() => [...document.querySelectorAll("#l1 .ss-row-actions button")].map((b) => getComputedStyle(b).backgroundColor))
  ok("neutro na marca, Apagar no perigo", cores[0] === "rgb(90, 69, 232)" && cores[1] === "rgb(184, 50, 74)", JSON.stringify(cores))

  // Estreito no meio do arraste: só o ícone (sem rótulo cortado); aberta: com o rótulo.
  ok("aberta com rótulo", await page.evaluate(() => getComputedStyle(document.querySelector("#l1 .ss-btn-danger")).fontSize !== "0px"))
  await arrasta(page, cdp, "l2", -50, { solta: false })
  ok("estreito sem rótulo", await page.evaluate(() => getComputedStyle(document.querySelector("#l2 .ss-btn-danger")).fontSize === "0px"))
  await toque(cdp, "touchEnd")
  await settle(page)
  ok("arrastar outra fechou a 1ª", (await tx(page, "l1")) === 0, String(await tx(page, "l1")))
  await arrasta(page, cdp, "l1", -110)
  await settle(page)

  // 2. Tocar no botão aciona.
  await tocaEm(page, cdp, "#l1 .ss-btn-danger")
  await settle(page, 150)
  ok("tocar no Apagar aciona", (await cliques(page)).includes("apagar-1"), JSON.stringify(await cliques(page)))
  await settle(page)
  ok("v1.103.0: o botão fecha a linha", (await tx(page, "l1")) === 0, String(await tx(page, "l1")))

  // 3. Tocar fora fecha.
  await page.evaluate(() => { window.cliques = [] })
  await arrasta(page, cdp, "l1", -120)
  await settle(page)
  await tocaEm(page, cdp, "#fora")
  await settle(page)
  ok("tocar fora fecha", (await tx(page, "l1")) === 0, String(await tx(page, "l1")))

  // 4. Tocar na linha aberta fecha sem o clique chegar à linha.
  await arrasta(page, cdp, "l1", -120)
  await settle(page)
  await tocaEm(page, cdp, "#l1 .ss-item-main")
  await settle(page)
  ok("tocar na linha fecha", (await tx(page, "l1")) === 0, String(await tx(page, "l1")))
  ok("o toque não chega à linha", !(await cliques(page)).includes("linha-1"), JSON.stringify(await cliques(page)))

  // 5. Abrir outra fecha a primeira.
  await arrasta(page, cdp, "l1", -120)
  await settle(page)
  await arrasta(page, cdp, "l2", -120)
  await settle(page)
  ok("a segunda abre", Math.abs((await tx(page, "l2")) + 160) < 1, String(await tx(page, "l2")))
  ok("a primeira fecha", (await tx(page, "l1")) === 0, String(await tx(page, "l1")))

  // 6. Rolar a página fecha.
  await page.evaluate(() => window.scrollBy(0, 40))
  await settle(page)
  ok("rolar fecha", (await tx(page, "l2")) === 0, String(await tx(page, "l2")))
  await page.evaluate(() => window.scrollTo(0, 0))
  await settle(page, 100)

  // 7. Passar da largura aberta é elástico e não clica; soltar para aberta.
  await page.evaluate(() => { window.cliques = [] })
  await arrasta(page, cdp, "l1", -360, { solta: false })
  const meio = await tx(page, "l1")
  ok("elástico: menos que o dedo e nunca além de +25% da largura", meio < -160 && meio > -160 - 390 * 0.25 - 1, String(meio))
  await toque(cdp, "touchEnd")
  await settle(page)
  ok("solta aberta em -160", Math.abs((await tx(page, "l1")) + 160) < 1, String(await tx(page, "l1")))
  ok("nada disparou", (await cliques(page)).length === 0, JSON.stringify(await cliques(page)))
  await tocaEm(page, cdp, "#fora")
  await settle(page)

  // 8. Arraste vertical não abre.
  await arrasta(page, cdp, "l2", -20, { dy: 120 })
  await settle(page)
  ok("vertical não abre", (await tx(page, "l2")) === 0, String(await tx(page, "l2")))
  await ctx.close()
}

// 9. Tab até um botão com a linha fechada abre (focus-visible).
{
  const { page, ctx } = await abre({ hasTouch: true, isMobile: true })
  await page.keyboard.press("Tab")
  await settle(page)
  ok("Tab abre a linha", Math.abs((await tx(page, "l1")) + 160) < 1, String(await tx(page, "l1")))
  ok("Tab: botão com rótulo", await page.evaluate(() => getComputedStyle(document.querySelector("#l1 .ss-row-actions button")).fontSize !== "0px"))
  await ctx.close()
}

// 10. Reduzir movimento: abre direto, sem transição.
{
  const { page, ctx, cdp } = await abre({ hasTouch: true, isMobile: true, reducedMotion: "reduce" })
  await arrasta(page, cdp, "l1", -120)
  await page.waitForTimeout(30)
  ok("sem transição", await page.evaluate(() => getComputedStyle(document.getElementById("l1")).transitionDuration.split(",").every((d) => parseFloat(d) === 0)))
  ok("já aberta", Math.abs((await tx(page, "l1")) + 160) < 1, String(await tx(page, "l1")))
  await ctx.close()
}

// 11. Mouse: nada muda (sem marca, ações escondidas até o hover, à vista no hover).
{
  const { page, ctx } = await abre({ viewport: { width: 1280, height: 800 } })
  ok("mouse: linha não marcada", !(await page.evaluate(() => document.getElementById("l1").hasAttribute("data-ss-swipe-row"))))
  const op = () => page.evaluate(() => getComputedStyle(document.querySelector("#l1 .ss-row-actions")).opacity)
  await page.mouse.move(5, 790)
  await settle(page)
  ok("mouse: escondidas sem hover", (await op()) === "0", await op())
  const b = await page.locator("#l1").boundingBox()
  await page.mouse.move(b.x + 20, b.y + 20)
  await settle(page)
  ok("mouse: aparecem no hover", (await op()) === "1", await op())
  ok("mouse: sem o ícone do modo", await page.evaluate(() => getComputedStyle(document.querySelector("#l1 .ss-row-swipe-icon")).display === "none"))
  await ctx.close()
}

await browser.close()
if (erros) { console.log(`${erros} falha(s)`); process.exit(1) }
console.log("ss_row_swipe_check: ok")
