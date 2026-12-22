// v1.83.0: a pilha de avisos (ss_toast_controller.js + v09_feedback.css) num navegador de verdade (Chromium do
// Playwright), com o Turbo 8 e o Stimulus de verdade: no máximo 3 visíveis (o 4º fecha o não sticky mais antigo; com
// todos sticky, o mais antigo), ss-toast:closed uma vez por aviso (inclusive no corte), o mesmo texto e tom renova sem
// inserir outro nó (ssToast() e turbo_stream append), desfazer sempre empilha, os antigos sobem/encolhem/desbotam
// (no topo descem), mouse em cima abre em lista e pausa, e com menos movimento a pilha fica sem transição.
// Roda onde há os pacotes playwright, @hotwired/turbo e @hotwired/stimulus (o v1_83_0_web_test.rb chama quando acha;
// à mão, no container da suíte):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 @hotwired/turbo@8 @hotwired/stimulus@3 >/dev/null &&
//     ln -s /tmp/x/node_modules /node_modules && cd /w && node rails/sample/test/js/ss_toast_stack_check.mjs'
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { dirname, join } from "node:path"
import { createRequire } from "node:module"
import { chromium } from "playwright"

const here = dirname(fileURLToPath(import.meta.url))
const controllers = join(here, "../../../app/javascript/componentes_ui/controllers")
const css = readFileSync(join(here, "../../../app/assets/tailwind/componentes_ui/v09_feedback.css"), "utf8")
const require = createRequire(join(process.cwd(), "x.js"))
const pkg = (name) => dirname(require.resolve(`${name}/package.json`))
const turboJs = readFileSync(join(pkg("@hotwired/turbo"), "dist/turbo.es2017-esm.js"), "utf8")
const stimulusJs = readFileSync(join(pkg("@hotwired/stimulus"), "dist/stimulus.js"), "utf8")

const BASE = "http://ss-toasts.test"
const page0 = (pos) => `<!doctype html><html lang="pt-BR"><head><meta charset="utf-8">
<style>:root { --ss-bounce: cubic-bezier(.34, 1.56, .64, 1); --ss-dur-indicator: .46s; --ss-dur-medium: .28s; --ss-dur-short: .18s; } body { margin: 0; height: 100vh; }
.ss-toast { display: inline-flex; align-items: center; gap: .65rem; min-height: 52px; padding: 0 1rem; border-radius: 999px;
  background: #1a1826; color: #fff; font: 600 14px sans-serif; box-sizing: border-box; }
.ss-toast button { min-height: 32px; }
${css}</style>
<script type="importmap">{"imports":{"@hotwired/stimulus":"/js/stimulus.js","@hotwired/turbo":"/js/turbo.js","componentes_ui/controllers/":"/c/"}}</script>
<script type="module">
  import * as Turbo from "@hotwired/turbo"
  import { Application } from "@hotwired/stimulus"
  import Toast, { ssToast } from "componentes_ui/controllers/ss_toast_controller.js"
  window.ssToast = ssToast
  window.Turbo = Turbo
  window.fechados = []
  document.addEventListener("ss-toast:closed", (e) => window.fechados.push(e.target.querySelector(".ss-toast-msg").textContent))
  const app = Application.start()
  app.register("ss-toast", Toast)
  window.ready = true
</script></head><body><h1 id="fora">Página</h1>
<div id="ss-toasts" class="ss-toasts" data-position="${pos}" aria-live="polite" aria-relevant="additions"></div>
</body></html>`

const toastHtml = (msg, { undo = false, sticky = false, tone = null } = {}) =>
  `<div class="ss-toast${tone ? ` is-${tone}` : ""}${sticky ? " is-paused" : ""}" role="${tone === "bad" ? "alert" : "status"}" style="--ss-toast-d:5s"
  data-controller="ss-toast" data-ss-toast-duration-value="5000" data-ss-toast-sticky-value="${sticky}"
  data-action="mouseenter->ss-toast#pause mouseleave->ss-toast#resume focusin->ss-toast#pause focusout->ss-toast#resume">` +
  (undo ? '<span class="ss-toast-timer num" aria-hidden="true" data-ss-toast-target="timer">5</span>' : "") +
  `<span class="ss-toast-msg">${msg}</span>` +
  (undo ? '<form class="ss-toast-undo"><button type="button">Desfazer</button></form>' : "") +
  '<button type="button" class="ss-toast-close" aria-label="Fechar aviso" data-action="ss-toast#close">×</button></div>'

let erros = 0
const ok = (nome, cond, extra = "") => { if (!cond) { erros++; console.log("FALHOU:", nome, extra) } }

const browser = await chromium.launch()

async function abre(pos = "bottom-right", opts = {}) {
  const ctx = await browser.newContext({ viewport: { width: 1280, height: 800 }, ...opts })
  const page = await ctx.newPage()
  if (process.env.DEBUG) { page.on("console", (m) => console.log("console:", m.text())); page.on("pageerror", (e) => console.log("pageerror:", e.message)) }
  await page.route(`${BASE}/**`, async (route) => {
    const path = new URL(route.request().url()).pathname
    if (path === "/js/turbo.js") return route.fulfill({ contentType: "text/javascript", body: turboJs })
    if (path === "/js/stimulus.js") return route.fulfill({ contentType: "text/javascript", body: stimulusJs })
    if (path.startsWith("/c/")) {
      const file = path.slice(3).replace(/(\.js)?$/, ".js")
      return route.fulfill({ contentType: "text/javascript", body: readFileSync(join(controllers, file), "utf8") })
    }
    return route.fulfill({ contentType: "text/html; charset=utf-8", body: page0(pos) })
  })
  await page.goto(`${BASE}/`)
  await page.waitForFunction(() => window.ready)
  return { page, ctx }
}

const append = (page, html) => page.evaluate((h) => window.Turbo.renderStreamMessage(
  `<turbo-stream action="append" target="ss-toasts"><template>${h}</template></turbo-stream>`), html)
const msgs = (page) => page.$$eval("#ss-toasts .ss-toast:not([data-ss-leaving])", (ts) => ts.map((t) => t.querySelector(".ss-toast-msg").textContent))
const rects = (page) => page.$$eval("#ss-toasts .ss-toast:not([data-ss-leaving])", (ts) => Object.fromEntries(ts.map((t) => {
  const r = t.getBoundingClientRect()
  return [t.querySelector(".ss-toast-msg").textContent, { top: r.top, bottom: r.bottom, w: r.width, op: Number(getComputedStyle(t).opacity) }]
})))
const settle = (page, ms = 700) => page.waitForTimeout(ms)

// 1. Três avisos empilham: os antigos acima, menores e mais apagados.
{
  const { page, ctx } = await abre()
  await page.evaluate(() => { window.ssToast("Upload concluído", { tone: "good" }) })
  await settle(page, 120)
  await page.evaluate(() => { window.ssToast("Novo comentário") })
  await settle(page, 120)
  await page.evaluate(() => { window.ssToast("Alterações salvas", { tone: "good" }) })
  await settle(page)
  const r = await rects(page)
  ok("3 avisos", (await msgs(page)).length === 3, JSON.stringify(await msgs(page)))
  ok("o do meio 12 px acima", Math.abs((r["Alterações salvas"].top - r["Novo comentário"].top) - 12) < 1.5, JSON.stringify(r))
  ok("o mais antigo 12 px acima do meio", Math.abs((r["Novo comentário"].top - r["Upload concluído"].top) - 12) < 1.5, JSON.stringify(r))
  ok("opacidades 1 / 0,7 / 0,4", Math.abs(r["Alterações salvas"].op - 1) < .02 && Math.abs(r["Novo comentário"].op - .7) < .02 && Math.abs(r["Upload concluído"].op - .4) < .02, JSON.stringify(r))
  ok("o novo por cima", await page.evaluate(() => {
    const ts = [...document.querySelectorAll("#ss-toasts .ss-toast")]
    return Number(ts[2].style.zIndex) > Number(ts[1].style.zIndex) && Number(ts[1].style.zIndex) > Number(ts[0].style.zIndex)
  }))

  // 2. Mouse em cima: abre em lista (sem sobrepor), todos pausados; sair fecha.
  const box = await page.locator("#ss-toasts .ss-toast", { hasText: "Alterações salvas" }).boundingBox()
  await page.mouse.move(box.x + box.width / 2, box.y + box.height / 2)
  await settle(page)
  const a = await rects(page)
  ok("aberta", await page.evaluate(() => document.getElementById("ss-toasts").classList.contains("is-open")))
  ok("em lista", a["Novo comentário"].bottom <= a["Alterações salvas"].top + .5 && a["Upload concluído"].bottom <= a["Novo comentário"].top + .5, JSON.stringify(a))
  ok("aberta sem desbotar", a["Upload concluído"].op > .98, JSON.stringify(a))
  ok("todos pausados", await page.evaluate(() => [...document.querySelectorAll("#ss-toasts .ss-toast")].every((t) => t.classList.contains("is-paused"))))
  await page.waitForTimeout(5500)
  ok("pausado não sai", (await msgs(page)).length === 3, JSON.stringify(await msgs(page)))
  await page.mouse.move(5, 5)
  await settle(page)
  ok("fechou ao sair", await page.evaluate(() => !document.getElementById("ss-toasts").classList.contains("is-open")))
  ok("retomou", await page.evaluate(() => [...document.querySelectorAll("#ss-toasts .ss-toast")].every((t) => !t.classList.contains("is-paused"))))
  await page.waitForTimeout(5600)
  ok("saem no tempo deles", (await msgs(page)).length === 0, JSON.stringify(await msgs(page)))
  await ctx.close()
}

// 3. O 4º fecha o não sticky mais antigo, com ss-toast:closed uma vez por aviso.
{
  const { page, ctx } = await abre()
  await page.evaluate(() => window.ssToast("Sem conexão", { tone: "bad" })) // sticky
  await append(page, toastHtml("Pedido excluído", { undo: true }))
  await append(page, toastHtml("Cliente salvo"))
  await settle(page, 200)
  await append(page, toastHtml("Nota emitida"))
  await settle(page)
  ok("limite 3", JSON.stringify(await msgs(page)) === JSON.stringify(["Sem conexão", "Cliente salvo", "Nota emitida"]), JSON.stringify(await msgs(page)))
  ok("closed do cortado", JSON.stringify(await page.evaluate(() => window.fechados)) === JSON.stringify(["Pedido excluído"]), JSON.stringify(await page.evaluate(() => window.fechados)))
  // Todos sticky: corta o mais antigo.
  await page.evaluate(() => { window.ssToast("Erro A", { tone: "bad" }); window.ssToast("Erro B", { tone: "bad" }) })
  await settle(page)
  ok("sticky: o mais antigo sai", JSON.stringify(await msgs(page)) === JSON.stringify(["Sem conexão", "Erro A", "Erro B"]), JSON.stringify(await msgs(page)))
  await page.evaluate(() => window.ssToast("Erro C", { tone: "bad" }))
  await settle(page)
  ok("todos sticky: corta o mais antigo", JSON.stringify(await msgs(page)) === JSON.stringify(["Erro A", "Erro B", "Erro C"]), JSON.stringify(await msgs(page)))
  const closed = await page.evaluate(() => window.fechados)
  ok("closed uma vez por aviso", JSON.stringify(closed) === JSON.stringify(["Pedido excluído", "Cliente salvo", "Nota emitida", "Sem conexão"]), JSON.stringify(closed))
  await ctx.close()
}

// 4. Repetido renova (ssToast e turbo_stream) sem inserir nó; desfazer sempre empilha.
{
  const { page, ctx } = await abre()
  await page.evaluate(() => {
    window.added = 0
    new MutationObserver((ms) => ms.forEach((m) => { window.added += [...m.addedNodes].filter((n) => n.classList?.contains("ss-toast")).length }))
      .observe(document.getElementById("ss-toasts"), { childList: true })
  })
  await page.evaluate(() => window.ssToast("Salvo", { tone: "good" }))
  await settle(page, 200)
  await page.evaluate(() => window.ssToast("Outro"))
  await page.waitForTimeout(3000)
  await page.evaluate(() => window.ssToast("Salvo", { tone: "good" }))
  await append(page, toastHtml("Salvo", { tone: "good" }))
  await settle(page, 300)
  ok("um Salvo", (await msgs(page)).filter((m) => m === "Salvo").length === 1, JSON.stringify(await msgs(page)))
  ok("sem nó novo ao renovar", (await page.evaluate(() => window.added)) === 2, String(await page.evaluate(() => window.added)))
  ok("renovado vai para a frente", (await page.evaluate(() => {
    const ts = [...document.querySelectorAll("#ss-toasts .ss-toast")]
    const z = (m) => Number(ts.find((t) => t.textContent.includes(m)).style.zIndex)
    return z("Salvo") > z("Outro")
  })))
  ok("outro tom é outro aviso", await page.evaluate(() => { window.ssToast("Salvo", { tone: "bad" }); return true }))
  await settle(page, 200)
  ok("dois Salvo de tons diferentes", (await msgs(page)).filter((m) => m === "Salvo").length === 2, JSON.stringify(await msgs(page)))
  await page.waitForTimeout(2300)
  ok("renovado ainda na tela (5 s a partir da renovação)", (await msgs(page)).includes("Salvo"), JSON.stringify(await msgs(page)))
  // Desfazer com o mesmo texto: empilha.
  await append(page, toastHtml("Pedido excluído", { undo: true }))
  await append(page, toastHtml("Pedido excluído", { undo: true }))
  await settle(page, 200)
  ok("desfazer empilha", (await msgs(page)).filter((m) => m === "Pedido excluído").length === 2, JSON.stringify(await msgs(page)))
  await ctx.close()
}

// 5. No topo, o mais novo fica em cima e os antigos descem.
{
  const { page, ctx } = await abre("top-center")
  await page.evaluate(() => { window.ssToast("Um") })
  await settle(page, 120)
  await page.evaluate(() => { window.ssToast("Dois") })
  await settle(page)
  const r = await rects(page)
  ok("topo: o antigo desce 12 px", Math.abs((r["Um"].bottom - r["Dois"].bottom) - 12) < 1.5, JSON.stringify(r))
  await ctx.close()
}

// 5b. Pilha aberta: arrastar um aviso de trás o leva para o lado sem descer até o da frente; solto antes do limite,
// volta ao lugar dele na lista.
{
  const { page, ctx } = await abre("bottom-right")
  await page.evaluate(() => { window.ssToast("Upload concluído"); window.ssToast("Novo comentário"); window.ssToast("Alterações salvas") })
  await settle(page)
  const frente = await page.locator("#ss-toasts .ss-toast", { hasText: "Alterações salvas" }).boundingBox()
  await page.mouse.move(frente.x + frente.width / 2, frente.y + frente.height / 2)
  await settle(page)
  const antes = (await rects(page))["Upload concluído"]
  const atras = await page.locator("#ss-toasts .ss-toast", { hasText: "Upload concluído" }).boundingBox()
  const y = atras.y + atras.height / 2
  await page.mouse.move(atras.x + 20, y)
  await page.mouse.down()
  for (const dx of [30, 40, 50, 50, 50, 50, 50]) { await page.mouse.move(atras.x + dx, y); await page.waitForTimeout(40) }
  const durante = (await rects(page))["Upload concluído"]
  ok("arrasto aberto mantém a altura", Math.abs(durante.top - antes.top) < 6, JSON.stringify({ antes, durante }))
  await page.mouse.up()
  await settle(page)
  const depois = (await rects(page))["Upload concluído"]
  ok("solto volta ao lugar", Math.abs(depois.top - antes.top) < 1.5, JSON.stringify({ antes, depois }))
  await ctx.close()
}

// 6. Menos movimento: a pilha continua, sem transição nem animação.
{
  const { page, ctx } = await abre("bottom-right", { reducedMotion: "reduce" })
  await page.evaluate(() => { window.ssToast("Um"); window.ssToast("Dois") })
  await page.waitForTimeout(80)
  const r = await rects(page)
  ok("sem movimento: já empilhado", Math.abs((r["Dois"].top - r["Um"].top) - 12) < 1.5 && Math.abs(r["Um"].op - .7) < .02, JSON.stringify(r))
  ok("sem transição", await page.evaluate(() => [...document.querySelectorAll("#ss-toasts .ss-toast")].every((t) => {
    const cs = getComputedStyle(t)
    return cs.transitionDuration.split(",").every((d) => parseFloat(d) === 0) && cs.animationName === "none"
  })))
  await page.click("#ss-toasts .ss-toast:last-child .ss-toast-close")
  ok("sai na hora", (await msgs(page)).length === 1, JSON.stringify(await msgs(page)))
  await ctx.close()
}

await browser.close()
if (erros) { console.log(`${erros} falha(s)`); process.exit(1) }
console.log("ss_toast_stack ok")
