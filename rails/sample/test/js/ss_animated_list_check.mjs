// v1.94.0: a lista que anima o item que entra ou sai por Turbo Stream (ss_animated_list_controller.js + ss_collapse.js)
// num navegador de verdade, no Chromium e no Firefox do Playwright, com o Turbo 8 e o Stimulus de verdade: append,
// prepend, before e after abrem espaço; remove encolhe (inert, aria-hidden) e só depois tira; nada salta no fim e não
// sobra estilo inline; vale em <li> (pai com gap), <div> e <tr>; replace não anima; stream de outra lista passa
// direto; item que o ss-undoable já encolheu sai na hora; foco vai ao vizinho e quem entra não pega o foco; com
// prefers-reduced-motion ou .ss-reduce-motion no <html>, entra e sai na hora. O ss-undoable em <tr> também fecha.
// Roda onde há os pacotes playwright, @hotwired/turbo e @hotwired/stimulus (o v1_94_0_web_test.rb chama quando acha;
// à mão, no container da suíte):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 @hotwired/turbo@8 @hotwired/stimulus@3 >/dev/null &&
//     ln -s /tmp/x/node_modules /node_modules && cd /w && node rails/sample/test/js/ss_animated_list_check.mjs'
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { dirname, join } from "node:path"
import { createRequire } from "node:module"
import { chromium, firefox } from "playwright"

const here = dirname(fileURLToPath(import.meta.url))
const controllers = join(here, "../../../app/javascript/componentes_ui/controllers")
const require = createRequire(join(process.cwd(), "x.js"))
const pkg = (name) => dirname(require.resolve(`${name}/package.json`))
const turboJs = readFileSync(join(pkg("@hotwired/turbo"), "dist/turbo.es2017-esm.js"), "utf8")
const stimulusJs = readFileSync(join(pkg("@hotwired/stimulus"), "dist/stimulus.js"), "utf8")

const BASE = "http://ss-animated-list.test"
const DUR = 400
const li = (id, txt = id) => `<li id="${id}" class="item"><span>${txt}</span> <button type="button" id="${id}-b">Ação ${txt}</button></li>`
const tr = (id) => `<tr id="${id}"><td>${id}</td><td><button type="button" id="${id}-b">Ação</button></td></tr>`
const page0 = `<!doctype html><html lang="pt-BR"><head><meta charset="utf-8">
<style>:root { --ss-dur-medium: ${DUR / 1000}s; --ss-ease-enter: cubic-bezier(.2, 0, 0, 1); --ss-ease-exit: cubic-bezier(.4, 0, 1, 1); }
* { box-sizing: border-box; } body { margin: 0; font: 16px/1.5 sans-serif; }
ul { list-style: none; margin: 0; padding: 0; display: grid; gap: 8px; width: 320px; }
.item { padding: 12px 16px; border: 1px solid #ccc; border-radius: 12px; }
#divs > div { padding: 10px; margin-bottom: 6px; background: #eee; }
table { border-collapse: collapse; width: 320px; } td { padding: 10px 12px; border-bottom: 1px solid #ccc; }
tr:last-child td { border-bottom: 0; }</style>
<script type="importmap">{"imports":{"@hotwired/stimulus":"/js/stimulus.js","@hotwired/turbo":"/js/turbo.js","componentes_ui/controllers/":"/c/"}}</script>
<script type="module">
  import * as Turbo from "@hotwired/turbo"
  import { Application } from "@hotwired/stimulus"
  import List from "componentes_ui/controllers/ss_animated_list_controller.js"
  import Undoable from "componentes_ui/controllers/ss_undoable_controller.js"
  window.Turbo = Turbo
  const app = Application.start()
  app.register("ss-animated-list", List)
  app.register("ss-undoable", Undoable)
  window.ready = true
</script></head><body>
<ul id="lista" data-controller="ss-animated-list">${li("a")}${li("b")}${li("c")}${li("d")}</ul>
<div id="divs" data-controller="ss-animated-list"><div id="d1">um</div><div id="d2">dois</div><div id="d3">três</div></div>
<table><tbody id="linhas" data-controller="ss-animated-list">${tr("r1")}${tr("r2")}${tr("r3")}</tbody></table>
<ul id="outra">${li("o1")}${li("o2")}</ul>
<table><tbody id="desfazer">
  <tr id="u1" data-controller="ss-undoable" data-ss-undoable-message-value="Linha removida"><td>u1</td><td><form action="/x" method="post" data-action="submit->ss-undoable#remove"><button id="u1-b">Remover</button></form></td></tr>
  <tr id="u2"><td>u2</td><td>fica</td></tr></tbody></table>
<p><button id="fora">Fora</button></p>
</body></html>`

let erros = 0
let nav = ""
const ok = (nome, cond, extra = "") => { if (!cond) { erros++; console.log(`FALHOU [${nav}]:`, nome, extra) } }

async function abre(browser, opts = {}) {
  const ctx = await browser.newContext({ viewport: { width: 800, height: 900 }, ...opts })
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
    return route.fulfill({ contentType: "text/html; charset=utf-8", body: page0 })
  })
  await page.goto(`${BASE}/`)
  await page.waitForFunction(() => window.ready && document.querySelector("#lista").matches("[data-controller]"))
  await page.waitForTimeout(50)
  // Amostra por quadro: o topo de `watch` e se `gone` ainda está na página. Liga antes do stream.
  await page.evaluate(() => {
    window.sample = (watch, gone) => {
      const s = []
      const w = document.getElementById(watch)
      const t0 = performance.now()
      const tick = () => {
        s.push({ t: performance.now() - t0, top: w.getBoundingClientRect().top, in: gone ? !!document.getElementById(gone) : null })
        if (performance.now() - t0 < 1200) requestAnimationFrame(tick)
      }
      requestAnimationFrame(tick)
      return s
    }
    window.stream = (html) => window.Turbo.renderStreamMessage(html)
  })
  return { page, ctx }
}

const ts = (action, target, html = "") => `<turbo-stream action="${action}" target="${target}"><template>${html}</template></turbo-stream>`
const h = (page, id) => page.evaluate((i) => { const e = document.getElementById(i); return e ? e.getBoundingClientRect().height : null }, id)
const top = (page, id) => page.evaluate((i) => document.getElementById(i).getBoundingClientRect().top, id)
const run = (page, html) => page.evaluate((x) => window.stream(x), html)
const limpo = (page, id) => page.evaluate((i) => {
  const e = document.getElementById(i)
  return !e.getAttribute("style") && !e.hasAttribute("data-ss-entering") && !e.querySelector("[data-ss-collapse], td[style]") && e.getAnimations({ subtree: true }).length === 0
}, id)

// Remove `id` com o stream, vigia o vizinho `next` e confere: no meio, encolhido e inert; no fim, fora; sem salto.
async function removeSemSalto(page, id, next, nome) {
  const cheio = await h(page, id)
  const alvo = await top(page, id)
  await page.evaluate(([n, g]) => {
    window.amostra = window.sample(n, g)
    // O instante exato em que o Turbo tira o item: o vizinho não pode mexer entre o antes e o depois (o depois numa
    // microtarefa, antes do quadro seguinte, quando a margem do vizinho já saiu).
    const el = document.getElementById(g)
    const viz = document.getElementById(n)
    el.remove = function () { window.salto = { antes: viz.getBoundingClientRect().top }; Element.prototype.remove.call(this); queueMicrotask(() => { window.salto.depois = viz.getBoundingClientRect().top }) }
  }, [next, id])
  await run(page, ts("remove", id))
  await page.waitForTimeout(DUR / 2)
  const meio = await h(page, id)
  ok(`${nome}: no meio, encolhendo`, meio !== null && meio > 0.5 && meio < cheio - 2, JSON.stringify({ cheio, meio }))
  ok(`${nome}: inert e aria-hidden`, await page.evaluate((i) => { const e = document.getElementById(i); return e?.inert === true && e.getAttribute("aria-hidden") === "true" }, id))
  await page.waitForTimeout(DUR + 300)
  ok(`${nome}: saiu do DOM`, (await h(page, id)) === null)
  const s = await page.evaluate(() => window.amostra)
  const salto = await page.evaluate(() => window.salto)
  ok(`${nome}: o vizinho terminou no lugar do que saiu`, Math.abs((await top(page, next)) - alvo) < 0.6, JSON.stringify({ alvo, fim: await top(page, next) }))
  ok(`${nome}: sem salto ao sair do DOM`, salto && Math.abs(salto.depois - salto.antes) < 0.6, JSON.stringify(salto))
  const quadros = s.filter((x) => x.in)
  const maxPasso = Math.max(...quadros.slice(1).map((x, i) => Math.abs(x.top - quadros[i].top)))
  ok(`${nome}: o vizinho sobe aos poucos`, maxPasso < cheio * 0.6, JSON.stringify({ maxPasso, cheio }))
}

for (const [nome, tipo] of [["chromium", chromium], ["firefox", firefox]]) {
  nav = nome
  const browser = await tipo.launch()

  // 1. Entrada em <li> (append, prepend, before, after), o vizinho descendo e nada sobrando no fim.
  {
    const { page, ctx } = await abre(browser)
    await page.focus("#a-b")
    const cTop = await top(page, "c")
    await page.evaluate(() => { window.amostra = window.sample("c", null) })
    await run(page, ts("after", "b", li("b2", "cópia de b")))
    await page.waitForTimeout(DUR / 2)
    const meio = await h(page, "b2")
    const cheio = await h(page, "a")
    ok("after: no meio, abrindo", meio > 0.5 && meio < cheio - 2, JSON.stringify({ meio, cheio }))
    const cMeio = await top(page, "c")
    ok("after: o de baixo desce aos poucos", cMeio > cTop + 1 && cMeio < cTop + cheio + 8 - 1, JSON.stringify({ cTop, cMeio }))
    ok("after: não rouba o foco", await page.evaluate(() => document.activeElement.id === "a-b"))
    ok("after: sem região viva", await page.evaluate(() => !document.getElementById("b2").hasAttribute("aria-live")))
    await page.waitForTimeout(DUR + 200)
    ok("after: altura cheia no fim", Math.abs((await h(page, "b2")) - cheio) < 0.6)
    ok("after: o de baixo no lugar final", Math.abs((await top(page, "c")) - (cTop + cheio + 8)) < 0.6)
    ok("after: nada inline no fim", await limpo(page, "b2"))
    const s = await page.evaluate(() => window.amostra)
    const maxPasso = Math.max(...s.slice(1).map((x, i) => Math.abs(x.top - s[i].top)))
    ok("after: sem salto no vizinho", maxPasso < cheio * 0.6, JSON.stringify({ maxPasso }))

    for (const [acao, alvo, id] of [["append", "lista", "z1"], ["prepend", "lista", "z0"], ["before", "c", "z2"]]) {
      await run(page, ts(acao, alvo, li(id)))
      await page.waitForTimeout(DUR / 2)
      const m = await h(page, id)
      ok(`${acao}: anima`, m > 0.5 && m < cheio - 2, JSON.stringify({ m }))
      await page.waitForTimeout(DUR + 200)
      ok(`${acao}: cheio e limpo`, Math.abs((await h(page, id)) - cheio) < 0.6 && (await limpo(page, id)))
    }
    // O que já estava na página e o replace não animam.
    await run(page, ts("replace", "z1", li("z1", "trocado")))
    await page.waitForTimeout(30)
    ok("replace não anima", await page.evaluate(() => document.getElementById("z1").getAnimations().length === 0 && !document.getElementById("z1").getAttribute("style")))
    ok("o resto não animou", await page.evaluate(() => ["a", "c", "d"].every((i) => !document.getElementById(i).getAttribute("style"))))
    // Stream de outra lista passa direto.
    await run(page, ts("remove", "o1"))
    await page.waitForTimeout(40)
    ok("outra lista: remove na hora", (await h(page, "o1")) === null)
    await run(page, ts("append", "outra", li("o3")))
    await page.waitForTimeout(40)
    ok("outra lista: append sem animar", await page.evaluate(() => document.getElementById("o3").getAnimations().length === 0))
    await ctx.close()
  }

  // 2. Saída em <li> (pai com gap), <div> (margem) e <tr>, com foco passando ao vizinho.
  {
    const { page, ctx } = await abre(browser)
    await page.focus("#b-b")
    await removeSemSalto(page, "b", "c", "li")
    ok("foco foi ao próximo", await page.evaluate(() => document.activeElement.id === "c-b"), await page.evaluate(() => document.activeElement.id))
    await page.focus("#d-b")
    await run(page, ts("remove", "d"))
    await page.waitForTimeout(DUR + 300)
    ok("último: foco foi ao anterior", await page.evaluate(() => document.activeElement.id === "c-b"), await page.evaluate(() => document.activeElement.id))
    // O Turbo desliga o botão que enviou (o foco cai no <body>) antes de o remove chegar: o foco ainda vai ao vizinho.
    await page.focus("#a-b")
    await page.evaluate(() => { document.getElementById("a-b").disabled = true })
    await run(page, ts("remove", "a"))
    await page.waitForTimeout(DUR + 300)
    ok("botão desligado no envio: foco foi ao próximo", await page.evaluate(() => document.activeElement.id === "c-b"), await page.evaluate(() => document.activeElement.id))
    await removeSemSalto(page, "d1", "d2", "div")
    await removeSemSalto(page, "r2", "r3", "tr")
    await run(page, ts("append", "linhas", tr("r4")))
    await page.waitForTimeout(DUR / 2)
    const m = await h(page, "r4")
    const cheio = await h(page, "r1")
    ok("tr append: anima", m > 0.5 && m < cheio - 2, JSON.stringify({ m, cheio }))
    ok("tr append: célula embrulhada só durante", await page.evaluate(() => !!document.querySelector("#r4 [data-ss-collapse]")))
    await page.waitForTimeout(DUR + 200)
    ok("tr append: cheio e limpo", Math.abs((await h(page, "r4")) - cheio) < 1.2 && (await limpo(page, "r4")), JSON.stringify({ h: await h(page, "r4"), cheio }))
    ok("tr append: o botão voltou para a célula", await page.evaluate(() => document.querySelector("#r4 > td > button#r4-b") !== null))
    await ctx.close()
  }

  // 3. ss-undoable em <tr>: encolhe a linha e o remove do servidor depois tira na hora, sem animar de novo.
  {
    const { page, ctx } = await abre(browser)
    await page.evaluate(() => { document.getElementById("desfazer").setAttribute("data-controller", "ss-animated-list") })
    await page.waitForTimeout(50)
    const cheio = await h(page, "u1")
    const u2 = await top(page, "u2")
    await page.evaluate(() => document.querySelector("#u1 form").requestSubmit())
    await page.waitForTimeout(DUR + 200)
    ok("undoable tr: encolheu", (await h(page, "u1")) < 1.2, JSON.stringify({ cheio, h: await h(page, "u1") }))
    ok("undoable tr: o de baixo subiu", Math.abs((await top(page, "u2")) - (u2 - cheio)) < 1.2)
    const t0 = Date.now()
    await run(page, ts("remove", "u1"))
    await page.waitForFunction(() => !document.getElementById("u1"), null, { timeout: 2000 })
    ok("undoable tr: remove do servidor sai na hora", Date.now() - t0 < DUR / 2, `${Date.now() - t0} ms`)
    await ctx.close()
  }

  // 4. Menos movimento (sistema e .ss-reduce-motion): entra e sai na hora.
  for (const [rotulo, opts, classe] of [["prefers-reduced-motion", { reducedMotion: "reduce" }, false], [".ss-reduce-motion", {}, true]]) {
    const { page, ctx } = await abre(browser, opts)
    if (classe) await page.evaluate(() => document.documentElement.classList.add("ss-reduce-motion"))
    const cheio = await h(page, "a")
    await run(page, ts("after", "a", li("n1")))
    await page.waitForTimeout(40)
    ok(`${rotulo}: entra cheio`, Math.abs((await h(page, "n1")) - cheio) < 0.6 && (await limpo(page, "n1")))
    await page.focus("#b-b")
    await run(page, ts("remove", "b"))
    await page.waitForTimeout(40)
    ok(`${rotulo}: sai na hora`, (await h(page, "b")) === null)
    ok(`${rotulo}: foco no vizinho`, await page.evaluate(() => document.activeElement.id === "c-b"))
    await run(page, ts("remove", "r2"))
    await page.waitForTimeout(40)
    ok(`${rotulo}: tr sai na hora`, (await h(page, "r2")) === null)
    await ctx.close()
  }

  await browser.close()
}

if (erros) { console.log(`${erros} falha(s)`); process.exit(1) }
console.log("ss_animated_list ok")
