// v1.110.0: o arrastar com ações na central de notificações (Ss::NotificationCenterComponent(swipe: true):
// ss_row_swipe_controller.js + v1850_row_swipe_web.css + v11040_row_swipe_table_web.css + v11100_ncenter_swipe_web.css,
// com o v19_produto.css da central) num navegador de verdade (Chromium do Playwright, toque pelo CDP) com o Stimulus de
// verdade, sobre o HTML do componente (fixtures/ncenter_swipe.html, conferido pelo v1_110_0_web_test.rb): no toque o
// aviso abre com Lida, Silenciar e Arquivar (Arquivar na borda), passar da largura aberta não envia nada, Lida e Arquivar
// enviam e fecham, o Silenciar abre o balão das horas sem fechar a linha e a hora envia, o aviso lido só tem o Arquivar,
// uma aberta por página, Tab abre, Reduzir movimento sem transição; com o mouse nada muda (sem o gesto, sem o Silenciar
// do gesto e sem os rótulos, com o vão de antes).
// Roda onde há os pacotes playwright e @hotwired/stimulus (à mão):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 @hotwired/stimulus@3 >/dev/null &&
//     ln -s /tmp/x/node_modules /node_modules && cd /w && node rails/sample/test/js/ss_ncenter_swipe_check.mjs'
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { dirname, join } from "node:path"
import { createRequire } from "node:module"
import { chromium } from "playwright"

const here = dirname(fileURLToPath(import.meta.url))
const controllers = join(here, "../../../app/javascript/componentes_ui/controllers")
const tw = join(here, "../../../app/assets/tailwind/componentes_ui")
const css = ["v09_feedback.css", "v18_web.css", "v19_produto.css", "v1850_row_swipe_web.css", "v11040_row_swipe_table_web.css",
  "v11100_ncenter_swipe_web.css"].map((f) => readFileSync(join(tw, f), "utf8")).join("\n")
const central = readFileSync(join(here, "fixtures/ncenter_swipe.html"), "utf8")
const require = createRequire(join(process.cwd(), "x.js"))
const pkg = (name) => dirname(require.resolve(`${name}/package.json`))
const stimulusJs = readFileSync(join(pkg("@hotwired/stimulus"), "dist/stimulus.js"), "utf8")

const BASE = "http://ss-ncenter-swipe.test"
const page0 = `<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<style>:root { --ss-dur-medium: .28s; --ss-dur-short: .18s; --accent: #5a45e8; --accent-solid: #5a45e8; --danger: #b8324a;
  --surface: #fff; --line: #ddd; --field: #f4f4f6; --ink: #111; --ink-2: #333; --muted: #666; --r-card: 16px; --ss-card-pad: 1rem; font-size: 16px; }
body { margin: 0; font: 14px sans-serif; } .contents { display: contents; } .sr-only, .ss-sr { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); }
.ss-icon-btn { display: inline-grid; place-items: center; width: 32px; height: 32px; } .ss-icon-btn svg, .ss-ncenter svg { width: 16px; height: 16px; }
.ss-icon-tile { display: inline-grid; place-items: center; width: 2.5rem; height: 2.5rem; } .fim { height: 1600px; } main { padding: 0 8px; overflow: hidden; }
${css}</style>
<script type="importmap">{"imports":{"@hotwired/stimulus":"/js/stimulus.js","componentes_ui/controllers/":"/c/"}}</script>
<script type="module">
  import { Application } from "@hotwired/stimulus"
  import Swipe from "componentes_ui/controllers/ss_row_swipe_controller.js"
  import Popover from "componentes_ui/controllers/ss_popover_controller.js"
  window.envios = []
  document.addEventListener("submit", (e) => { e.preventDefault(); e.stopImmediatePropagation(); window.envios.push(new URL(e.target.action).pathname + new URL(e.target.action).search) }, true)
  document.addEventListener("click", (e) => { const a = e.target.closest("a[href]"); if (a) e.preventDefault() }, true)
  const app = Application.start()
  app.register("ss-row-swipe", Swipe)
  app.register("ss-popover", Popover)
  setTimeout(() => { window.ready = true }, 50)
</script></head><body><h1 id="fora" style="height:80px;margin:0">Avisos</h1><main>${central}</main><div class="fim"></div></body></html>`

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
async function arrasta(page, cdp, id, dx, { solta = true } = {}) {
  const b = await page.locator(`#${id}`).boundingBox()
  const x0 = b.x + b.width - 60, y0 = b.y + 24
  await toque(cdp, "touchStart", x0, y0)
  for (let i = 1; i <= 12; i++) await toque(cdp, "touchMove", x0 + (dx * i) / 12, y0)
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
const settle = (page, ms = 450) => page.waitForTimeout(ms)
const envios = (page) => page.evaluate(() => window.envios.slice())
const L1 = "nc-item-1", L2 = "nc-item-2"
const BTN = `#${L1} .ss-ncenter-actions`

// 1. Toque: o aviso não lido com Lida, Silenciar e Arquivar (3 botões); o lido só com o Arquivar.
{
  const { page, ctx, cdp } = await abre({ hasTouch: true, isMobile: true })
  ok("aviso marcado", await page.evaluate((i) => document.getElementById(i).hasAttribute("data-ss-swipe-row"), L1))
  ok("3 botões no não lido", (await page.evaluate((i) => document.getElementById(i).style.getPropertyValue("--ss-swipe-n"), L1)) === "3")
  ok("1 botão no lido", (await page.evaluate((i) => document.getElementById(i).style.getPropertyValue("--ss-swipe-n"), L2)) === "1")
  ok("em repouso, faixa sem largura", (await page.locator(BTN).boundingBox()).width === 0)

  await arrasta(page, cdp, L1, -200)
  await settle(page)
  ok("abre em -240", Math.abs((await tx(page, L1)) + 240) < 1, String(await tx(page, L1)))
  const caixas = await page.evaluate((s) => [...document.querySelector(s).children].map((c) => { const r = c.getBoundingClientRect(); return { x: r.left, w: Math.round(r.width), t: c.textContent.trim() } }), BTN)
  ok("três botões de 80 px", caixas.length === 3 && caixas.every((c) => Math.abs(c.w - 80) <= 1), JSON.stringify(caixas))
  ok("Lida, Silenciar e Arquivar (na borda)", caixas[0].t === "Lida" && caixas[1].t.includes("Silenciar") && caixas[2].t === "Arquivar" &&
    caixas[0].x < caixas[1].x && caixas[1].x < caixas[2].x, JSON.stringify(caixas))
  const borda = await page.evaluate((s) => document.querySelector(s).getBoundingClientRect().right, BTN)
  ok("a faixa termina na borda do aviso", Math.abs(borda - 382) <= 1, String(borda))
  ok("aberta não enviou nada", (await envios(page)).length === 0)
  const fios = await page.evaluate((s) => [...document.querySelectorAll(`${s} > * > button.ss-icon-btn, ${s} > * > .ss-popover-host > button`)].map((b) => getComputedStyle(b).borderLeftWidth), BTN)
  ok("fio entre os botões (não no 1º)", fios[0] === "0px" && fios[1] === "1px" && fios[2] === "1px", JSON.stringify(fios))

  // 2. Passar da largura aberta é elástico e não envia.
  await arrasta(page, cdp, L1, -360)
  await settle(page)
  ok("passar do fim não envia", (await envios(page)).length === 0, JSON.stringify(await envios(page)))
  ok("segue aberta", Math.abs((await tx(page, L1)) + 240) < 1, String(await tx(page, L1)))

  // 3. Lida envia e fecha.
  await tocaEm(page, cdp, `${BTN} button[aria-label='Marcar como lida']`)
  await settle(page)
  ok("Lida envia", (await envios(page)).includes("/n/1/lida"), JSON.stringify(await envios(page)))
  ok("Lida fecha", (await tx(page, L1)) === 0, String(await tx(page, L1)))

  // 4. Silenciar abre o balão das horas sem fechar; a hora envia.
  await arrasta(page, cdp, L1, -200)
  await settle(page)
  await tocaEm(page, cdp, `${BTN} .ss-popover-host > button`)
  await settle(page, 600)
  ok("o balão abre", await page.evaluate(() => document.getElementById("nc-mute-1").matches(":popover-open")))
  ok("a linha segue aberta com o balão", Math.abs((await tx(page, L1)) + 240) < 1, String(await tx(page, L1)))
  const box = await page.evaluate(() => { const r = document.getElementById("nc-mute-1").getBoundingClientRect(); return { l: r.left, r: r.right, t: r.top, b: r.bottom } })
  ok("o balão dentro da tela", box.l >= 0 && box.r <= 390 && box.t >= 0 && box.b <= 800, JSON.stringify(box))
  await tocaEm(page, cdp, "#nc-mute-1 form:last-of-type button")
  await settle(page)
  ok("a hora envia", (await envios(page)).includes("/n/1/silenciar?horas=8"), JSON.stringify(await envios(page)))

  // 5. Arquivar envia; abrir outra fecha a primeira.
  await page.evaluate(() => document.getElementById("nc-mute-1").hidePopover?.())
  await tocaEm(page, cdp, "#fora")
  await settle(page)
  await arrasta(page, cdp, L1, -200)
  await settle(page)
  await arrasta(page, cdp, L2, -100)
  await settle(page)
  ok("a segunda abre em -80", Math.abs((await tx(page, L2)) + 80) < 1, String(await tx(page, L2)))
  ok("a primeira fecha", (await tx(page, L1)) === 0, String(await tx(page, L1)))
  await tocaEm(page, cdp, `#${L2} .ss-ncenter-actions button[aria-label=Arquivar]`)
  await settle(page)
  ok("Arquivar envia", (await envios(page)).includes("/n/2/arquivar"), JSON.stringify(await envios(page)))

  // 6. Rolar fecha.
  await arrasta(page, cdp, L1, -200)
  await settle(page)
  await page.evaluate(() => window.scrollBy(0, 40))
  await settle(page)
  ok("rolar fecha", (await tx(page, L1)) === 0, String(await tx(page, L1)))
  await ctx.close()
}

// 7. Tab num botão da linha fechada abre (focus-visible), com rótulo.
{
  const { page, ctx } = await abre({ hasTouch: true, isMobile: true })
  await page.locator(`#${L1} .ss-ncenter-main`).focus()
  await page.keyboard.press("Tab")
  await settle(page)
  ok("Tab abre a linha", Math.abs((await tx(page, L1)) + 240) < 1, String(await tx(page, L1)))
  ok("Tab: no Lida", await page.evaluate(() => document.activeElement.getAttribute("aria-label") === "Marcar como lida"))
  await ctx.close()
}

// 8. Reduzir movimento: abre direto, sem transição.
{
  const { page, ctx, cdp } = await abre({ hasTouch: true, isMobile: true, reducedMotion: "reduce" })
  await arrasta(page, cdp, L1, -200)
  await page.waitForTimeout(30)
  ok("sem transição", await page.evaluate((i) => getComputedStyle(document.getElementById(i)).transitionDuration.split(",").every((d) => parseFloat(d) === 0), L1))
  ok("já aberta", Math.abs((await tx(page, L1)) + 240) < 1, String(await tx(page, L1)))
  await ctx.close()
}

// 9. Mouse: nada muda (sem o gesto, sem o Silenciar do gesto, sem rótulos, o vão de antes).
{
  const { page, ctx } = await abre({ viewport: { width: 1024, height: 800 } })
  ok("mouse: sem o gesto", !(await page.evaluate((i) => document.getElementById(i).hasAttribute("data-ss-swipe-row"), L1)))
  const vis = await page.evaluate((s) => [...document.querySelector(s).children].map((c) => getComputedStyle(c).display), BTN)
  ok("mouse: o Silenciar do gesto escondido", vis[1] === "none" && vis[0] !== "none" && vis[2] !== "none", JSON.stringify(vis))
  ok("mouse: sem rótulos", await page.evaluate((s) => [...document.querySelectorAll(`${s} .ss-row-swipe-label`)].every((e) => getComputedStyle(e).display === "none"), BTN))
  ok("mouse: vão de antes", (await page.evaluate((s) => getComputedStyle(document.querySelector(s)).columnGap, BTN)) === "1.6px")
  ok("mouse: o Silenciar de baixo à vista", await page.evaluate(() => getComputedStyle(document.querySelector("#nc-item-1 .ss-ncenter-extra .ss-ncenter-mute")).display !== "none"))
  await ctx.close()
}

await browser.close()
if (erros) { console.log(`${erros} falha(s)`); process.exit(1) }
console.log("ss_ncenter_swipe_check: ok")
