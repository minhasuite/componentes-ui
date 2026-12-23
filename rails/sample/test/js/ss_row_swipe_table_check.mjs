// v1.104.0: o arrastar com ações na tabela (Ss::DataTableComponent#actions(swipe: true): ss_row_swipe_controller.js +
// v1850_row_swipe_web.css + v11040_row_swipe_table_web.css, com o cartão do v09_dados.css) num navegador de verdade
// (Chromium do Playwright, toque pelo CDP) com o Stimulus de verdade: no celular e no toque o tr em cartão abre da
// metade em diante e volta antes, o .ss-row-swipe-only aparece e o .ss-row-swipe-hide some, o menu ⋮ vira botão e abre
// o balão, tocar na linha aberta só fecha (o click da linha não sai), tocar na fechada clica como antes, Tab abre,
// Reduzir movimento sem transição; a tabela com stack: false, a tabela larga no tablet com toque e o mouse ficam como
// antes (sem o gesto, o lápis e o ⋮ à vista).
// Roda onde há os pacotes playwright e @hotwired/stimulus (o v1_104_0_web_test.rb chama quando acha; à mão):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 @hotwired/stimulus@3 >/dev/null &&
//     ln -s /tmp/x/node_modules /node_modules && cd /w && node rails/sample/test/js/ss_row_swipe_table_check.mjs'
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { dirname, join } from "node:path"
import { createRequire } from "node:module"
import { chromium } from "playwright"

const here = dirname(fileURLToPath(import.meta.url))
const controllers = join(here, "../../../app/javascript/componentes_ui/controllers")
const tw = join(here, "../../../app/assets/tailwind/componentes_ui")
const css = ["v09_feedback.css", "v09_dados.css", "v18_web.css", "v1850_row_swipe_web.css", "v11040_row_swipe_table_web.css"]
  .map((f) => readFileSync(join(tw, f), "utf8")).join("\n")
const require = createRequire(join(process.cwd(), "x.js"))
const pkg = (name) => dirname(require.resolve(`${name}/package.json`))
const stimulusJs = readFileSync(join(pkg("@hotwired/stimulus"), "dist/stimulus.js"), "utf8")

const BASE = "http://ss-row-swipe-table.test"
// O tr clica como o ss-table#go e o select dos produtos: ignora o clique que veio de link, botão ou form.
// O que o Ss::DataTableComponent#actions(swipe: true) desenha, com o bloco do produto (lápis com rótulo do gesto,
// Remover só no gesto e, na recorrente, o menu ⋮ que vira "Mais"; na outra o menu some com o gesto).
const acoes = (n, mais) => `<td class="ss-dt-actions" data-col="_actions" data-label="Ações"><div class="ss-row-actions is-reveal is-swipe" data-controller="ss-row-swipe">
  <a class="ss-icon-btn is-sm" aria-label="Editar" href="#e${n}" onclick="event.preventDefault(); window.cliques.push('editar-${n}')"><svg viewBox="0 0 24 24"></svg><span class="ss-row-swipe-label" aria-hidden="true">Editar</span></a>
  <form class="ss-row-swipe-only" onsubmit="event.preventDefault(); window.cliques.push('remover-${n}')"><button type="submit" class="is-danger"><svg class="ss-row-swipe-icon"></svg>Remover</button></form>
  <span class="${mais ? "" : "ss-row-swipe-hide"}"><span class="ss-popover-host" data-controller="ss-popover"><button type="button" class="ss-icon-btn is-sm" popovertarget="p${n}" aria-label="Mais ações" style="anchor-name:--p${n}" data-ss-popover-target="trigger"><svg viewBox="0 0 24 24"></svg><span class="ss-row-swipe-label" aria-hidden="true">Mais</span></button>
    <div id="p${n}" popover="auto" class="ss-popover" style="position-anchor:--p${n}" data-placement="bottom-end" data-ss-popover-target="panel" data-action="toggle->ss-popover#place"><button type="button" id="futuro${n}" onclick="window.cliques.push('futuro-${n}')">Remover este e os próximos</button></div></span></span>
</div></td>`
const linha = (n, nome, mais = false) => `<tr id="${n}" onclick="if (!event.target.closest('a, button, input, form, [popover]')) window.cliques.push('linha-${n}')"><td data-col="d" data-label="Descrição">${nome}</td><td data-col="v" data-label="Valor">R$ 10,00</td>${acoes(n, mais)}</tr>`
const tabela = (id, extra = "") => `<div class="ss-dt${extra}" id="${id}"><div class="ss-card ss-dt-scroll"><table class="ss-table"><tbody>
  ${linha(`${id}1`, "Mercado")}${linha(`${id}2`, "Aluguel", true)}</tbody></table></div></div>`
const page0 = `<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<style>:root { --ss-dur-medium: .28s; --ss-dur-short: .18s; --accent-solid: #5a45e8; --danger: #b8324a; --surface: #fff; --line: #ddd; font-size: 16px; }
body { margin: 0; font: 14px sans-serif; } .ss-table { width: 100%; border-collapse: collapse; } .ss-table td { padding: 8px; }
.ss-dt-scroll { overflow-x: auto; } .ss-icon-btn { display: inline-grid; place-items: center; width: 32px; height: 32px; } .ss-icon-btn svg { width: 16px; height: 16px; }
.fim { height: 1600px; }
${css}</style>
<script type="importmap">{"imports":{"@hotwired/stimulus":"/js/stimulus.js","componentes_ui/controllers/":"/c/"}}</script>
<script type="module">
  import { Application } from "@hotwired/stimulus"
  import Swipe from "componentes_ui/controllers/ss_row_swipe_controller.js"
  import Popover from "componentes_ui/controllers/ss_popover_controller.js"
  window.cliques = []
  const app = Application.start()
  app.register("ss-row-swipe", Swipe)
  app.register("ss-popover", Popover)
  setTimeout(() => { window.ready = true }, 50)
</script></head><body><h1 id="fora" style="height:80px;margin:0">Lançamentos</h1>
${tabela("a")}
${tabela("s", " is-scroll")}
<div class="ss-dt" id="z"><div class="ss-card ss-dt-scroll"><table class="ss-table"><tbody>
  <tr id="z1" onclick="if (!event.target.closest('a, button, input, form, [popover]')) window.cliques.push('linha-z1')"><td data-col="d" data-label="Descrição">Pago</td><td data-col="v" data-label="Valor">R$ 10,00</td><td class="ss-dt-actions" data-col="_actions" data-label="Ações"><div class="ss-row-actions is-reveal is-swipe" data-controller="ss-row-swipe"></div></td></tr>
  <tr id="z2" onclick="if (!event.target.closest('a, button, input, form, [popover]')) window.cliques.push('linha-z2')"><td data-col="d" data-label="Descrição">Só o menu</td><td data-col="v" data-label="Valor">R$ 10,00</td><td class="ss-dt-actions" data-col="_actions" data-label="Ações"><div class="ss-row-actions is-reveal is-swipe" data-controller="ss-row-swipe"><span class="ss-row-swipe-hide"><button type="button" class="ss-icon-btn is-sm" aria-label="Mais ações"></button></span></div></td></tr>
</tbody></table></div></div>
<div class="ss-dt" id="p"><div class="ss-card ss-dt-scroll"><table class="ss-table"><tbody>
  <tr id="p1"><td data-col="d" data-label="Descrição">Parcela</td><td data-col="v" data-label="Valor">R$ 10,00</td><td class="ss-dt-actions" data-col="_actions" data-label="Ações"><div class="ss-row-actions is-swipe" data-controller="ss-row-swipe">
    <a class="ss-btn ss-btn-ghost ss-btn-sm" href="#cobrar" onclick="event.preventDefault()"><svg viewBox="0 0 24 24"></svg><span class="ss-row-swipe-label">Cobrar</span></a>
    <div class="ss-popover-host" data-controller="ss-popover"><button type="button" popovertarget="pp1" style="anchor-name:--pp1" data-ss-popover-target="trigger">✓ Receber</button>
      <div id="pp1" popover="auto" class="ss-popover" style="position-anchor:--pp1; width: 16rem" data-placement="bottom-end" data-ss-popover-target="panel" data-action="toggle->ss-popover#place">Baixar</div></div>
  </div></td></tr>
</tbody></table></div></div>
<ul class="ss-list"><li class="ss-item" id="v1" onclick="window.cliques.push('linha-v1')"><span class="ss-item-main">Lista sem ação</span><div class="ss-row-actions is-swipe" data-controller="ss-row-swipe"></div></li></ul>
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
async function arrasta(page, cdp, id, dx) {
  const b = await page.locator(`#${id}`).boundingBox()
  const x0 = b.x + b.width - 60, y0 = b.y + 24
  await toque(cdp, "touchStart", x0, y0)
  for (let i = 1; i <= 12; i++) await toque(cdp, "touchMove", x0 + (dx * i) / 12, y0)
  await toque(cdp, "touchEnd")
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
const marcada = (page, id) => page.evaluate((i) => document.getElementById(i).hasAttribute("data-ss-swipe-row"), id)
const visivel = (page, sel) => page.evaluate((s) => { const e = document.querySelector(s); return !!e && e.checkVisibility() }, sel)
const largura = (page, id) => page.evaluate((i) => document.querySelector(`#${i} .ss-row-actions`).getBoundingClientRect().width, id)
const settle = (page, ms = 450) => page.waitForTimeout(ms)
const cliques = (page) => page.evaluate(() => window.cliques.slice())
const limpa = (page) => page.evaluate(() => { window.cliques = [] })

// 1. Celular com toque: o tr em cartão é marcado; a célula sai do fluxo; Remover aparece, o ⋮ da não recorrente some.
{
  const { page, ctx, cdp } = await abre({ hasTouch: true, isMobile: true })
  ok("tr do cartão marcado", await marcada(page, "a1"))
  ok("stack: false não liga", !(await marcada(page, "s1")))
  ok("célula fora do fluxo", await page.evaluate(() => getComputedStyle(document.querySelector("#a1 td.ss-dt-actions")).display === "contents"))
  ok("2 botões na comum", await page.evaluate(() => document.getElementById("a1").style.getPropertyValue("--ss-swipe-n") === "2"))
  ok("3 botões na recorrente", await page.evaluate(() => document.getElementById("a2").style.getPropertyValue("--ss-swipe-n") === "3"))
  ok("em repouso sem largura", (await largura(page, "a1")) === 0)

  await arrasta(page, cdp, "a1", -60)
  await settle(page)
  ok("antes da metade volta", (await tx(page, "a1")) === 0, String(await tx(page, "a1")))
  ok("arrastar não clicou a linha", (await cliques(page)).length === 0, JSON.stringify(await cliques(page)))

  await arrasta(page, cdp, "a1", -110)
  await settle(page)
  ok("da metade abre em -160", Math.abs((await tx(page, "a1")) + 160) < 1, String(await tx(page, "a1")))
  ok("botões com 160 px", Math.abs((await largura(page, "a1")) - 160) < 1, String(await largura(page, "a1")))
  ok("Remover à vista", await visivel(page, "#a1 .ss-row-swipe-only button"))
  const larguras = await page.evaluate(() => ["#a1 a.ss-icon-btn", "#a1 .ss-row-swipe-only button"].map((s) => Math.round(document.querySelector(s).getBoundingClientRect().width)))
  ok("link e form com 80 px cada", larguras.every((w) => Math.abs(w - 80) <= 1), JSON.stringify(larguras))
  ok("⋮ da comum escondido", !(await visivel(page, "#a1 .ss-popover-host > button")))
  ok("Editar com rótulo", await visivel(page, "#a1 a .ss-row-swipe-label"))
  const cores = await page.evaluate(() => ["#a1 a.ss-icon-btn", "#a1 .ss-row-swipe-only button"].map((s) => getComputedStyle(document.querySelector(s)).backgroundColor))
  ok("Editar na marca, Remover no perigo", cores[0] === "rgb(90, 69, 232)" && cores[1] === "rgb(184, 50, 74)", JSON.stringify(cores))
  ok("aberta não clicou nada", (await cliques(page)).length === 0, JSON.stringify(await cliques(page)))

  // Tocar na linha aberta só fecha: o click do tr (row_href, select do produto) não sai.
  await tocaEm(page, cdp, "#a1 td[data-col=d]")
  await settle(page)
  ok("tocar na aberta fecha", (await tx(page, "a1")) === 0, String(await tx(page, "a1")))
  ok("o click não chega ao tr", !(await cliques(page)).includes("linha-a1"), JSON.stringify(await cliques(page)))
  // Fechada, o toque na linha clica como antes.
  await tocaEm(page, cdp, "#a1 td[data-col=d]")
  await settle(page, 150)
  ok("fechada: o toque clica a linha", (await cliques(page)).includes("linha-a1"), JSON.stringify(await cliques(page)))

  // Botões acionam.
  await limpa(page)
  await arrasta(page, cdp, "a1", -120)
  await settle(page)
  await tocaEm(page, cdp, "#a1 .ss-row-swipe-only button")
  await settle(page, 150)
  ok("Remover aciona", (await cliques(page)).includes("remover-a1"), JSON.stringify(await cliques(page)))
  ok("Remover não clica a linha", !(await cliques(page)).includes("linha-a1"), JSON.stringify(await cliques(page)))
  await settle(page)
  ok("o botão fecha a linha depois de acionar", (await tx(page, "a1")) === 0, String(await tx(page, "a1")))
  await arrasta(page, cdp, "a1", -120)
  await settle(page)
  await tocaEm(page, cdp, "#fora")
  await settle(page)
  ok("tocar fora fecha", (await tx(page, "a1")) === 0, String(await tx(page, "a1")))

  // Recorrente: Mais abre o menu de hoje, e o item dele aciona.
  await limpa(page)
  await arrasta(page, cdp, "a2", -200)
  await settle(page)
  ok("recorrente abre em -240", Math.abs((await tx(page, "a2")) + 240) < 1, String(await tx(page, "a2")))
  const tres = await page.evaluate(() => ["#a2 a.ss-icon-btn", "#a2 .ss-row-swipe-only button", "#a2 .ss-popover-host > button"].map((s) => Math.round(document.querySelector(s).getBoundingClientRect().width)))
  ok("três botões com 80 px cada", tres.every((w) => Math.abs(w - 80) <= 1), JSON.stringify(tres))
  ok("Mais à vista com rótulo", await visivel(page, "#a2 .ss-popover-host .ss-row-swipe-label"))
  await tocaEm(page, cdp, "#a2 .ss-popover-host > button")
  await settle(page, 600) // a entrada do balão com mola (v09_feedback.css, v1.99.0) acaba antes do toque no item
  ok("Mais abre o balão", await page.evaluate(() => document.getElementById("pa2").matches(":popover-open")))
  ok("a linha segue aberta com o balão", Math.abs((await tx(page, "a2")) + 240) < 1, String(await tx(page, "a2")))
  await tocaEm(page, cdp, "#futuroa2")
  await settle(page, 150)
  ok("item do menu aciona", (await cliques(page)).includes("futuro-a2"), JSON.stringify(await cliques(page)))
  ok("o item do menu não fecha a linha", Math.abs((await tx(page, "a2")) + 240) < 1, String(await tx(page, "a2")))
  ok("o menu não clica a linha", !(await cliques(page)).includes("linha-a2"), JSON.stringify(await cliques(page)))

  // Abrir outra fecha a primeira; rolar fecha.
  await tocaEm(page, cdp, "#fora")
  await settle(page)
  await arrasta(page, cdp, "a1", -120)
  await settle(page)
  await arrasta(page, cdp, "a2", -200)
  await settle(page)
  ok("abrir outra fecha a 1ª", (await tx(page, "a1")) === 0, String(await tx(page, "a1")))
  await page.evaluate(() => window.scrollBy(0, 40))
  await settle(page)
  ok("rolar fecha", (await tx(page, "a2")) === 0, String(await tx(page, "a2")))
  await ctx.close()
}

// 2. Tab até o Editar abre a linha (sem o gesto), com o rótulo.
{
  const { page, ctx } = await abre({ hasTouch: true, isMobile: true })
  await page.keyboard.press("Tab")
  await settle(page)
  ok("Tab foca o Editar", await page.evaluate(() => document.activeElement?.getAttribute("aria-label") === "Editar"))
  ok("Tab abre a linha", Math.abs((await tx(page, "a1")) + 160) < 1, String(await tx(page, "a1")))
  await page.keyboard.press("Tab")
  await settle(page)
  ok("Tab seguinte: o Remover", await page.evaluate(() => document.activeElement?.textContent.trim() === "Remover"))
  await ctx.close()
}

// 3. Reduzir movimento: abre direto, sem transição.
{
  const { page, ctx, cdp } = await abre({ hasTouch: true, isMobile: true, reducedMotion: "reduce" })
  await arrasta(page, cdp, "a1", -120)
  await page.waitForTimeout(30)
  ok("sem transição", await page.evaluate(() => getComputedStyle(document.getElementById("a1")).transitionDuration.split(",").every((d) => parseFloat(d) === 0)))
  ok("já aberta", Math.abs((await tx(page, "a1")) + 160) < 1, String(await tx(page, "a1")))
  await ctx.close()
}

// 4. Tablet com toque e a tabela larga: sem o gesto, lápis e ⋮ à vista, Remover escondido.
{
  const { page, ctx } = await abre({ hasTouch: true, isMobile: true, viewport: { width: 1024, height: 800 } })
  ok("tablet: tr não marcado", !(await marcada(page, "a1")))
  ok("tablet: lápis à vista", await visivel(page, "#a1 a.ss-icon-btn"))
  ok("tablet: ⋮ à vista", await visivel(page, "#a1 .ss-popover-host > button"))
  ok("tablet: Remover escondido", !(await visivel(page, "#a1 .ss-row-swipe-only")))
  ok("tablet: sem rótulo do gesto", !(await visivel(page, "#a1 .ss-row-swipe-label")))
  ok("tablet: ações opacas", await page.evaluate(() => getComputedStyle(document.querySelector("#a1 .ss-row-actions")).opacity === "1"))
  await ctx.close()
}

// 5. Mouse: nada muda (sem marca, ações no hover, Remover escondido), também na janela estreita.
for (const width of [1280, 390]) {
  const { page, ctx } = await abre({ viewport: { width, height: 800 } })
  ok(`mouse ${width}: tr não marcado`, !(await marcada(page, "a1")))
  ok(`mouse ${width}: Remover escondido`, !(await visivel(page, "#a1 .ss-row-swipe-only")))
  ok(`mouse ${width}: ⋮ na comum também`, await page.evaluate(() => getComputedStyle(document.querySelector("#a1 .ss-popover-host > button")).display !== "none"))
  const op = () => page.evaluate(() => getComputedStyle(document.querySelector("#a1 .ss-row-actions")).opacity)
  await page.mouse.move(5, 790)
  await settle(page)
  ok(`mouse ${width}: escondidas sem hover`, (await op()) === "0", await op())
  await ctx.close()
}

// 6. v1.109.0: a linha sem nenhum botão do gesto (vazia, ou só com .ss-row-swipe-hide) não arrasta: sem marca, sem
// --ss-swipe-n, não sai do lugar e o toque abre a linha como sem o gesto. Vale para o tr e para a lista.
{
  const { page, ctx, cdp } = await abre({ hasTouch: true, isMobile: true })
  for (const id of ["z1", "z2", "v1"]) {
    await page.locator(`#${id}`).scrollIntoViewIfNeeded()
    await settle(page, 100)
    ok(`${id}: sem ação, não marcada`, !(await marcada(page, id)))
    ok(`${id}: sem --ss-swipe-n`, await page.evaluate((i) => document.getElementById(i).style.getPropertyValue("--ss-swipe-n") === "", id))
    await limpa(page)
    await arrasta(page, cdp, id, -120)
    await settle(page)
    ok(`${id}: arrastar não mexe a linha`, (await tx(page, id)) === 0, String(await tx(page, id)))
    ok(`${id}: sem is-open`, await page.evaluate((i) => !document.getElementById(i).classList.contains("is-open"), id))
    await limpa(page)
    await tocaEm(page, cdp, `#${id} ${id === "v1" ? ".ss-item-main" : "td[data-col=d]"}`)
    await settle(page, 150)
    ok(`${id}: o toque abre a linha`, (await cliques(page)).includes(`linha-${id}`), JSON.stringify(await cliques(page)))
  }
  // A do lado, com botões, segue com o gesto.
  ok("a1 com botões segue marcada", await marcada(page, "a1"))
  await ctx.close()
}

// 7. v1.109.0: o balão (Ss::PopoverComponent) solto ao lado de um link: botões de 80 px, e o balão aberto na linha
// arrastada fica dentro da tela (o CSS anchor ignorava o translate da linha e o painel saía à direita).
{
  const { page, ctx, cdp } = await abre({ hasTouch: true, isMobile: true })
  await page.locator("#p1").evaluate((e) => e.scrollIntoView({ block: "center" }))
  await settle(page, 100)
  await arrasta(page, cdp, "p1", -200)
  await settle(page)
  ok("p1 abre em -160", Math.abs((await tx(page, "p1")) + 160) < 1, String(await tx(page, "p1")))
  const ws = await page.evaluate(() => ["#p1 a.ss-btn", "#p1 .ss-popover-host"].map((s) => Math.round(document.querySelector(s).getBoundingClientRect().width)))
  ok("link e balão com 80 px cada", ws.every((w) => Math.abs(w - 80) <= 1), JSON.stringify(ws))
  await tocaEm(page, cdp, "#p1 .ss-popover-host > button")
  await settle(page, 600)
  ok("o balão abre", await page.evaluate(() => document.getElementById("pp1").matches(":popover-open")))
  const box = await page.evaluate(() => { const r = document.getElementById("pp1").getBoundingClientRect(); return { l: r.left, r: r.right, t: r.top, b: r.bottom } })
  ok("o balão dentro da tela", box.l >= 0 && box.r <= 390 && box.t >= 0 && box.b <= 800, JSON.stringify(box))
  await ctx.close()
}

await browser.close()
if (erros) { console.log(`${erros} falha(s)`); process.exit(1) }
console.log("ss_row_swipe_table_check: ok")
