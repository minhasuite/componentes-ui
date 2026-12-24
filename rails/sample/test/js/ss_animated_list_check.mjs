// v1.94.0: a lista que anima o item que entra ou sai por Turbo Stream (ss_animated_list_controller.js + ss_collapse.js)
// num navegador de verdade, no Chromium e no Firefox do Playwright, com o Turbo 8 e o Stimulus de verdade: append,
// prepend, before e after abrem espaço; remove encolhe (inert, aria-hidden) e só depois tira; nada salta no fim e não
// sobra estilo inline; vale em <li> (pai com gap), <div> e <tr>; replace não anima; stream de outra lista passa
// direto; item que o ss-undoable já encolheu sai na hora; foco vai ao vizinho e quem entra não pega o foco; com
// prefers-reduced-motion ou .ss-reduce-motion no <html>, entra e sai na hora. O ss-undoable em <tr> também fecha.
// v1.113.0: o filho direto marcado com data-ss-animated-list-enter entra ao carregar a página (<li>, <div>, <tr>), por
// carga direta, visita do Turbo e refresh por morph (a lista não reconecta); sem marca, neto marcado e item marcado fora
// da lista não animam; a marca some; Reduzir movimento (sistema e classe) não anima e tira a marca; prévia do cache
// (html[data-turbo-preview]) não anima nem consome a marca; voltar (restauração do cache) não anima de novo e o cache
// não guarda estilo inline mesmo saindo no meio da entrada; item de stream com a marca anima uma vez; sem estilo inline.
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
const head = (extra = "") => `<!doctype html><html lang="pt-BR"${extra}><head><meta charset="utf-8">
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
</script>`
const page0 = `${head()}</head><body>
<p><a id="ir-carga" href="/carga">carga</a></p>
<ul id="lista" data-controller="ss-animated-list">${li("a")}${li("b")}${li("c")}${li("d")}</ul>
<div id="divs" data-controller="ss-animated-list"><div id="d1">um</div><div id="d2">dois</div><div id="d3">três</div></div>
<table><tbody id="linhas" data-controller="ss-animated-list">${tr("r1")}${tr("r2")}${tr("r3")}</tbody></table>
<ul id="outra">${li("o1")}${li("o2")}</ul>
<table><tbody id="desfazer">
  <tr id="u1" data-controller="ss-undoable" data-ss-undoable-message-value="Linha removida"><td>u1</td><td><form action="/x" method="post" data-action="submit->ss-undoable#remove"><button id="u1-b">Remover</button></form></td></tr>
  <tr id="u2"><td>u2</td><td>fica</td></tr></tbody></table>
<p><button id="fora">Fora</button></p>
</body></html>`

// v1.113.0: a página que o servidor manda com os itens novos marcados (o redirect depois de criar).
const ENTER = "data-ss-animated-list-enter"
const marca = (html) => html.replace(/^<(\w+) /, `<$1 ${ENTER} `)
const pageCarga = (rm) => `${head(rm ? ' class="ss-reduce-motion"' : "")}</head><body>
<p><a id="ir-inicio" href="/">início</a> <a id="ir-carga" href="/carga">carga</a></p>
<ul id="lista" data-controller="ss-animated-list">${li("a")}${li("b")}${marca(li("m1", "novo"))}${li("c")}</ul>
<div id="divs" data-controller="ss-animated-list"><div id="d1">um</div><div id="d9" ${ENTER}>novo</div><div id="d2">dois</div></div>
<table><tbody id="linhas" data-controller="ss-animated-list">${tr("r1")}${marca(tr("r9"))}${tr("r2")}</tbody></table>
<ul id="solta">${marca(li("s1", "fora da lista"))}</ul>
<ul id="neto" data-controller="ss-animated-list"><li id="n1"><div id="n2" ${ENTER}>neto</div></li></ul>
</body></html>`
let refresh = 0
const pageMorph = () => {
  refresh++
  const itens = Array.from({ length: refresh }, (_, i) => (i + 1 === refresh ? marca(li(`m${i + 1}`)) : li(`m${i + 1}`))).join("")
  return `${head()}<meta name="turbo-refresh-method" content="morph"></head><body>
<ul id="lista" data-controller="ss-animated-list">${li("a")}${itens}</ul></body></html>`
}

let erros = 0
let nav = ""
const ok = (nome, cond, extra = "") => { if (!cond) { erros++; console.log(`FALHOU [${nav}]:`, nome, extra) } }

// Registra cada Element.animate: o id do item (o próprio ou o do <tr> das células) e as propriedades do 1º quadro.
const logAnimate = () => {
  window.anims = []
  const orig = Element.prototype.animate
  Element.prototype.animate = function (k, t) {
    window.anims.push({ id: this.closest("[id]")?.id, props: Object.keys(k[0] || {}), from: k[0] })
    return orig.call(this, k, t)
  }
}

async function abre(browser, { semAnimate, ...opts } = {}, path = "/") {
  const ctx = await browser.newContext({ viewport: { width: 800, height: 900 }, ...opts })
  await ctx.addInitScript(logAnimate)
  if (semAnimate) await ctx.addInitScript(() => { Element.prototype.animate = undefined })
  const page = await ctx.newPage()
  if (process.env.DEBUG) { page.on("console", (m) => console.log("console:", m.text())); page.on("pageerror", (e) => console.log("pageerror:", e.message)) }
  await page.route(`${BASE}/**`, async (route) => {
    const url = new URL(route.request().url())
    const rota = url.pathname
    if (rota === "/js/turbo.js") return route.fulfill({ contentType: "text/javascript", body: turboJs })
    if (rota === "/js/stimulus.js") return route.fulfill({ contentType: "text/javascript", body: stimulusJs })
    if (rota.startsWith("/c/")) {
      const file = rota.slice(3).replace(/(\.js)?$/, ".js")
      return route.fulfill({ contentType: "text/javascript", body: readFileSync(join(controllers, file), "utf8") })
    }
    const body = rota === "/carga" ? pageCarga(url.searchParams.has("rm")) : rota === "/morph" ? pageMorph() : page0
    return route.fulfill({ contentType: "text/html; charset=utf-8", body })
  })
  await page.goto(`${BASE}${path}`)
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
  return !e.hasAttribute("style") && !e.hasAttribute("data-ss-entering") && !e.querySelector("[data-ss-collapse], td[style]") && e.getAnimations({ subtree: true }).length === 0
}, id)


// v1.113.0: quantas vezes o item abriu (a animação dele com altura ou, no <tr>, a das células), sem contar a margem
// que o vizinho anima por causa do gap.
const cresceu = (page, id) => page.evaluate((i) => window.anims.filter((a) => a.id === i && (a.props.includes("height") || a.props.includes("paddingTop"))).length, id)
const abriuDoZero = (page, id) => page.evaluate((i) => window.anims.some((a) => a.id === i && a.from.height === "0px"), id)
const marcado = (page, id) => page.evaluate(([i, m]) => document.getElementById(i).hasAttribute(m), [id, ENTER])
const zera = (page) => page.evaluate(() => { window.anims = [] })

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

  // 5. v1.113.0: entrada ao carregar a página com a marca, em <li>, <div> e <tr>.
  {
    const { page, ctx } = await abre(browser, {}, "/carga")
    await page.waitForTimeout(30)
    for (const id of ["m1", "d9", "r9"]) {
      ok(`carga: ${id} marcado abre`, (await cresceu(page, id)) >= 1 && (await abriuDoZero(page, id)), JSON.stringify(await page.evaluate(() => window.anims)))
      ok(`carga: ${id} sem a marca`, !(await marcado(page, id)))
    }
    for (const id of ["a", "b", "c", "d1", "d2", "r1", "r2"]) ok(`carga: ${id} sem marca não abre`, (await cresceu(page, id)) === 0)
    ok("carga: marcado fora da lista não anima", (await cresceu(page, "s1")) === 0)
    ok("carga: neto marcado não anima", (await cresceu(page, "n2")) === 0 && (await cresceu(page, "n1")) === 0)
    ok("carga: não pega o foco", await page.evaluate(() => !document.activeElement || document.activeElement === document.body))
    ok("carga: sem região viva", await page.evaluate(() => !document.querySelector("[aria-live]")))
    await page.waitForTimeout(DUR + 300)
    const cheio = await h(page, "a")
    ok("carga: li cheio no fim", Math.abs((await h(page, "m1")) - cheio) < 0.6)
    ok("carga: div cheio no fim", Math.abs((await h(page, "d9")) - (await h(page, "d1"))) < 0.6)
    ok("carga: tr cheio no fim", Math.abs((await h(page, "r9")) - (await h(page, "r1"))) < 1.2)
    for (const id of ["m1", "d9", "r9"]) ok(`carga: ${id} limpo no fim`, await limpo(page, id))
    ok("carga: o botão voltou para a célula", await page.evaluate(() => document.querySelector("#r9 > td > button#r9-b") !== null))
    ok("carga: o vizinho sem margem inline", await page.evaluate(() => ["b", "c"].every((i) => !document.getElementById(i).getAttribute("style"))))

    // Item que entra por stream com a marca abre uma vez só.
    await zera(page)
    await run(page, ts("append", "lista", marca(li("m2"))))
    await page.waitForTimeout(DUR + 300)
    ok("stream com a marca: abre uma vez", (await cresceu(page, "m2")) === 1, String(await cresceu(page, "m2")))
    ok("stream com a marca: a marca some", !(await marcado(page, "m2")) && (await limpo(page, "m2")))

    // Prévia do cache: nada anima e a marca fica; sem a prévia, o render (aqui o turbo:morph) anima.
    await zera(page)
    await page.evaluate((m) => {
      document.documentElement.setAttribute("data-turbo-preview", "")
      document.body.insertAdjacentHTML("beforeend", `<ul id="pv" data-controller="ss-animated-list"><li id="p1" ${m}>prévia</li></ul>`)
    }, ENTER)
    await page.waitForTimeout(80)
    ok("prévia: não anima", (await cresceu(page, "p1")) === 0)
    ok("prévia: a marca fica", await marcado(page, "p1"))
    await page.evaluate(() => { document.documentElement.removeAttribute("data-turbo-preview"); document.dispatchEvent(new Event("turbo:morph")) })
    await page.waitForTimeout(30)
    ok("depois da prévia: anima uma vez", (await cresceu(page, "p1")) === 1 && !(await marcado(page, "p1")))
    await ctx.close()
  }

  // 6. v1.113.0: visita do Turbo anima; voltar (cache) não repete; sair no meio da entrada não suja o cache; a visita de
  // novo (prévia do cache e depois a página do servidor) anima uma vez.
  {
    const { page, ctx } = await abre(browser)
    await zera(page)
    await page.click("#ir-carga")
    await page.waitForFunction(() => location.pathname === "/carga" && document.getElementById("m1"))
    await page.waitForTimeout(30)
    ok("visita: m1 abre", (await cresceu(page, "m1")) === 1)
    await page.waitForTimeout(DUR + 300)
    await page.click("#ir-inicio")
    await page.waitForFunction(() => location.pathname === "/" && document.getElementById("d3"))
    await zera(page)
    await page.goBack()
    await page.waitForFunction(() => location.pathname === "/carga" && document.getElementById("m1"))
    await page.waitForTimeout(DUR)
    ok("voltar: nada anima", (await page.evaluate(() => window.anims.length)) === 0, JSON.stringify(await page.evaluate(() => window.anims)))
    ok("voltar: sem a marca", !(await marcado(page, "m1")) && !(await marcado(page, "r9")))

    // Sai no meio da entrada: o snapshot do cache não guarda estilo inline nem a <div> do <tr>.
    await page.click("#ir-inicio")
    await page.waitForFunction(() => location.pathname === "/" && document.getElementById("d3"))
    await page.click("#ir-carga")
    await page.waitForFunction(() => location.pathname === "/carga" && document.getElementById("m1") && !document.documentElement.hasAttribute("data-turbo-preview"))
    await page.waitForTimeout(DUR / 4)
    ok("visita de novo (prévia e servidor): m1 abre uma vez", (await cresceu(page, "m1")) === 1, String(await cresceu(page, "m1")))
    await page.click("#ir-inicio")
    await page.waitForFunction(() => location.pathname === "/" && document.getElementById("d3"))
    await zera(page)
    await page.goBack()
    await page.waitForFunction(() => location.pathname === "/carga" && document.getElementById("m1"))
    await page.waitForTimeout(40)
    ok("voltar no meio: nada anima", (await page.evaluate(() => window.anims.length)) === 0)
    for (const id of ["m1", "d9", "r9"]) ok(`voltar no meio: ${id} limpo`, await limpo(page, id))
    ok("voltar no meio: o botão está na célula", await page.evaluate(() => document.querySelector("#r9 > td > button#r9-b") !== null))
    await ctx.close()
  }

  // 7. v1.113.0: refresh por morph (a lista não reconecta) anima o item que voltou marcado, uma vez.
  {
    refresh = 0
    const { page, ctx } = await abre(browser, {}, "/morph")
    await page.waitForTimeout(30)
    ok("morph: a carga anima m1", (await cresceu(page, "m1")) === 1)
    await page.waitForTimeout(DUR + 300)
    await page.evaluate(() => { window.listaAntes = document.getElementById("lista"); window.morphs = 0; document.addEventListener("turbo:morph", () => window.morphs++) })
    await zera(page)
    await page.evaluate(() => window.Turbo.visit(location.href, { action: "replace" }))
    await page.waitForFunction(() => document.getElementById("m2"))
    await page.waitForTimeout(30)
    ok("morph: foi morph (a mesma lista)", await page.evaluate(() => window.morphs >= 1 && window.listaAntes === document.getElementById("lista")))
    ok("morph: m2 abre uma vez", (await cresceu(page, "m2")) === 1, JSON.stringify(await page.evaluate(() => window.anims)))
    ok("morph: m1 não abre de novo", (await cresceu(page, "m1")) === 0)
    ok("morph: a marca some", !(await marcado(page, "m2")))
    await page.waitForTimeout(DUR + 300)
    ok("morph: limpo no fim", await limpo(page, "m2"))
    await ctx.close()
  }

  // 8. v1.113.0: Reduzir movimento (sistema e .ss-reduce-motion) e navegador sem Element.animate: o marcado aparece na
  // hora e a marca sai.
  for (const [rotulo, opts, path] of [["prefers-reduced-motion", { reducedMotion: "reduce" }, "/carga"], [".ss-reduce-motion", {}, "/carga?rm=1"], ["sem Element.animate", { semAnimate: true }, "/carga"]]) {
    const { page, ctx } = await abre(browser, opts, path)
    await page.waitForTimeout(40)
    for (const id of ["m1", "d9", "r9"]) {
      ok(`${rotulo}: ${id} não anima`, (await cresceu(page, id)) === 0)
      ok(`${rotulo}: ${id} sem a marca`, !(await marcado(page, id)))
      ok(`${rotulo}: ${id} limpo`, await limpo(page, id))
    }
    ok(`${rotulo}: li cheio na hora`, Math.abs((await h(page, "m1")) - (await h(page, "a"))) < 0.6)
    ok(`${rotulo}: tr cheio na hora`, Math.abs((await h(page, "r9")) - (await h(page, "r1"))) < 1.2)
    await ctx.close()
  }

  await browser.close()
}

if (erros) { console.log(`${erros} falha(s)`); process.exit(1) }
console.log("ss_animated_list ok")
