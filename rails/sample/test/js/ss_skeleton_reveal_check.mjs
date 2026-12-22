// v1.95.0: o esqueleto que se revela com varredura (ss_skeleton_controller.js + v19_movimento.css) num navegador de
// verdade, no Chromium e no Firefox do Playwright, com o Turbo 8 e o Stimulus de verdade: o frame do
// Ss::SkeletonComponent revela o conteúdo com a máscara que anda (.ss-skel-reveal, a cópia do esqueleto com is-sweep
// por cima); no fim não sobra classe, máscara, cópia nem is-ss-revealing e o conteúdo fica clicável e selecionável; RTL
// usa a animação ao contrário; reveal "fade" faz o crossfade de antes (.ss-skel-in, sem máscara); navegar dentro do
// frame depois não anima; com prefers-reduced-motion ou .ss-reduce-motion no <html>, troca direto, sem classe; a classe
// solta num Turbo Stream varre e não deixa máscara no fim, e com Reduzir movimento não tem animação nem máscara.
// Roda onde há os pacotes playwright, @hotwired/turbo e @hotwired/stimulus (o v1_95_0_web_test.rb chama quando acha;
// à mão, no container da suíte):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 @hotwired/turbo@8 @hotwired/stimulus@3 >/dev/null &&
//     ln -s /tmp/x/node_modules /node_modules && cd /w && node rails/sample/test/js/ss_skeleton_reveal_check.mjs'
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { dirname, join } from "node:path"
import { createRequire } from "node:module"
import { chromium, firefox } from "playwright"

const here = dirname(fileURLToPath(import.meta.url))
const controllers = join(here, "../../../app/javascript/componentes_ui/controllers")
const css = readFileSync(join(here, "../../../app/assets/tailwind/componentes_ui/v19_movimento.css"), "utf8")
const require = createRequire(join(process.cwd(), "x.js"))
const pkg = (name) => dirname(require.resolve(`${name}/package.json`))
const turboJs = readFileSync(join(pkg("@hotwired/turbo"), "dist/turbo.es2017-esm.js"), "utf8")
const stimulusJs = readFileSync(join(pkg("@hotwired/stimulus"), "dist/stimulus.js"), "utf8")

const BASE = "http://ss-skeleton-reveal.test"
const DUR = 600
const skel = `<div class="ss-skel is-card" role="status" aria-busy="true"><span class="ss-sr">Carregando…</span><i></i><i></i><i></i></div>`
const frame = (id, extra = "") =>
  `<turbo-frame id="${id}" data-src="/frame/${id}" data-controller="ss-skeleton" ${extra}>${skel}</turbo-frame>`
const conteudo = (id) => `<turbo-frame id="${id}"><article id="${id}-c" class="cartao"><h3>Horta da varanda</h3>
<p id="${id}-t">Manjericão, alecrim e cebolinha.</p><button type="button" id="${id}-b" onclick="window.cliques++">Abrir</button>
<a id="${id}-nav" href="/frame/${id}?pagina=2">Mais</a></article></turbo-frame>`
const page0 = (dir) => `<!doctype html><html lang="pt-BR" dir="${dir}"><head><meta charset="utf-8">
<style>${css}
:root { --ss-dur-medium: ${DUR / 1000}s; }
* { box-sizing: border-box; } body { margin: 0; font: 16px/1.5 sans-serif; padding: 16px; }
turbo-frame { display: block; width: 360px; margin-bottom: 16px; }
.ss-skel i { display: block; height: 16px; margin: 8px 0; background: #ddd; } .ss-sr { position: absolute; clip: rect(0 0 0 0); }
.cartao { padding: 16px; border: 1px solid #ccc; border-radius: 12px; }</style>
<script type="importmap">{"imports":{"@hotwired/stimulus":"/js/stimulus.js","@hotwired/turbo":"/js/turbo.js","componentes_ui/controllers/":"/c/"}}</script>
<script type="module">
  import * as Turbo from "@hotwired/turbo"
  import { Application } from "@hotwired/stimulus"
  import Skeleton from "componentes_ui/controllers/ss_skeleton_controller.js"
  window.Turbo = Turbo
  window.cliques = 0
  window.classes = []
  window.snap = {}
  window.estado = (i) => {
    const c = document.getElementById(i + "-c")
    const f = document.getElementById(i)
    const cs = c && getComputedStyle(c)
    const mask = cs ? (cs.maskImage || cs.webkitMaskImage || "none") : null
    return {
      tem: !!c,
      cls: c ? c.className : null,
      pai: c ? c.parentElement.className : null,
      filhoCls: c ? [...f.children].map((x) => x.className).join("|") : null,
      mask,
      anim: cs ? cs.animationName : null,
      ghost: !!f.querySelector(".ss-skel-ghost"),
      ghostSweep: !!f.querySelector(".ss-skel-ghost.is-sweep"),
      ghostAria: f.querySelector(".ss-skel-ghost")?.getAttribute("aria-hidden"),
      revealing: f.classList.contains("is-ss-revealing"),
      anims: f.getAnimations({ subtree: true }).length,
    }
  }
  new MutationObserver((ms) => ms.forEach((m) => {
    // O meio da animação medido na própria página (o relógio do Playwright chega tarde): DUR/3 depois da classe.
    if (m.type === "attributes" && /ss-skel-(reveal|in)/.test(m.target.className) && m.target.parentElement?.id) {
      const f = m.target.parentElement.id
      setTimeout(() => { window.snap[f] = { ...window.estado(f), anim: getComputedStyle(m.target).animationName,
        ghostAnim: (() => { const g = document.querySelector("#" + f + " .ss-skel-ghost"); return g && getComputedStyle(g).animationName })() } }, ${DUR / 3})
    }
    if (m.type === "attributes" && m.target.className && typeof m.target.className === "string")
      window.classes.push(m.target.id + ":" + m.target.className)
    if (m.type === "childList") m.addedNodes.forEach((n) => n.className && typeof n.className === "string" && window.classes.push((n.id || "?") + ":" + n.className))
  })).observe(document.body, { subtree: true, childList: true, attributes: true, attributeFilter: ["class"] })
  Application.start().register("ss-skeleton", Skeleton)
  // O src só depois do controller conectado (como na página real, em que o frame lazy busca depois).
  await new Promise((r) => setTimeout(r, 50))
  document.querySelectorAll("turbo-frame[data-src]").forEach((f) => { f.src = f.dataset.src })
  window.ready = true
</script></head><body>
${frame("varre")}
${frame("fade", 'data-ss-skeleton-reveal-value="fade"')}
<div id="solto"></div>
</body></html>`

let erros = 0
let nav = ""
const ok = (nome, cond, extra = "") => { if (!cond) { erros++; console.log(`FALHOU [${nav}]:`, nome, extra) } }

async function abre(browser, { dir = "ltr", reduz = false, ...opts } = {}) {
  const ctx = await browser.newContext({ viewport: { width: 800, height: 900 }, ...opts })
  const page = await ctx.newPage()
  if (process.env.DEBUG) { page.on("console", (m) => console.log("console:", m.text())); page.on("pageerror", (e) => console.log("pageerror:", e.message)) }
  await page.route(`${BASE}/**`, async (route) => {
    const url = new URL(route.request().url())
    const path = url.pathname
    if (path === "/js/turbo.js") return route.fulfill({ contentType: "text/javascript", body: turboJs })
    if (path === "/js/stimulus.js") return route.fulfill({ contentType: "text/javascript", body: stimulusJs })
    if (path.startsWith("/c/")) {
      const file = path.slice(3).replace(/(\.js)?$/, ".js")
      return route.fulfill({ contentType: "text/javascript", body: readFileSync(join(controllers, file), "utf8") })
    }
    if (path.startsWith("/frame/")) {
      const id = path.slice(7)
      await new Promise((r) => setTimeout(r, url.searchParams.get("pagina") ? 0 : 300))
      const body = url.searchParams.get("pagina") ? conteudo(id).replace("Horta da varanda", "Página 2") : conteudo(id)
      return route.fulfill({ contentType: "text/html; charset=utf-8", body: `<html><body>${body}</body></html>` })
    }
    return route.fulfill({ contentType: "text/html; charset=utf-8", body: page0(dir) })
  })
    await page.goto(`${BASE}/`)
  if (reduz) await page.evaluate(() => document.documentElement.classList.add("ss-reduce-motion"))
  return { page, ctx }
}

const estado = (page, id) => page.evaluate((i) => window.estado(i), id)

async function chegou(page, id) {
  await page.waitForSelector(`#${id}-c`, { state: "attached", timeout: 5000 })
}

for (const [nome, tipo] of [["chromium", chromium], ["firefox", firefox]]) {
  const browser = await tipo.launch()

  // 1. Varredura: no meio, a máscara no filho do frame e a cópia do esqueleto com is-sweep por cima; no fim, limpo.
  {
    nav = `${nome} ltr`
    const { page, ctx } = await abre(browser)
    await page.waitForFunction(() => window.snap.varre)
    const meio = await page.evaluate(() => window.snap.varre)
    ok("meio: o filho do frame tem .ss-skel-reveal", /ss-skel-reveal/.test(meio.filhoCls), meio.filhoCls)
    ok("meio: máscara em gradiente", /linear-gradient/.test(meio.mask), meio.mask)
    ok("meio: animação ss-skel-reveal", meio.anim === "ss-skel-reveal", meio.anim)
    ok("meio: a cópia do esqueleto com is-sweep, fora do leitor de tela", meio.ghostSweep && meio.ghostAria === "true", JSON.stringify(meio))
    ok("meio: is-ss-revealing no frame", meio.revealing)
    await page.waitForTimeout(DUR + 300)
    const fim = await estado(page, "varre")
    ok("fim: depois do meio", !!fim.tem)
    ok("fim: sem classe", !/ss-skel-(reveal|in)/.test(fim.filhoCls), fim.filhoCls)
    ok("fim: sem máscara", fim.mask === "none", fim.mask)
    ok("fim: sem cópia nem is-ss-revealing", !fim.ghost && !fim.revealing)
    ok("fim: sem animação", fim.anims === 0, String(fim.anims))
    const hit = await page.evaluate(() => {
      const b = document.getElementById("varre-b").getBoundingClientRect()
      return document.elementFromPoint(b.x + b.width / 2, b.y + b.height / 2)?.id
    })
    ok("fim: o botão é o que está sob o clique", hit === "varre-b", hit)
    await page.click("#varre-b")
    ok("fim: clicável", (await page.evaluate(() => window.cliques)) === 1)
    const sel = await page.evaluate(() => {
      const r = document.createRange()
      r.selectNodeContents(document.getElementById("varre-t"))
      getSelection().removeAllRanges()
      getSelection().addRange(r)
      return getSelection().toString()
    })
    ok("fim: selecionável", sel.startsWith("Manjericão"), sel)
    ok("fim: user-select não desligado", (await page.evaluate(() => getComputedStyle(document.getElementById("varre-t")).userSelect)) !== "none")

    // 2. Crossfade (reveal "fade"): .ss-skel-in, sem máscara.
    await chegou(page, "fade")
    const log = await page.evaluate(() => window.classes.filter((c) => c.startsWith("fade-c:") || c.startsWith("?:")).join(" "))
    ok("fade: o filho passou por .ss-skel-in", /ss-skel-in/.test(log + (await estado(page, "fade")).filhoCls), log)
    ok("fade: nunca .ss-skel-reveal", !/fade-c:[^ ]*ss-skel-reveal/.test(log), log)
    await page.waitForTimeout(DUR + 300)
    const f2 = await estado(page, "fade")
    ok("fade: fim limpo", f2.mask === "none" && !/ss-skel-in/.test(f2.filhoCls) && !f2.ghost && !f2.revealing, JSON.stringify(f2))

    // 3. Navegar dentro do frame depois da 1ª carga: sem animação.
    await page.evaluate(() => { window.classes = [] })
    await page.click("#varre-nav")
    await page.waitForFunction(() => document.getElementById("varre-c")?.textContent.includes("Página 2"))
    await page.waitForTimeout(30)
    const n = await estado(page, "varre")
    const log3 = await page.evaluate(() => window.classes.join(" "))
    ok("navegar no frame: sem classe nem cópia", !/ss-skel-(reveal|in)/.test(n.filhoCls + log3) && !n.ghost, log3)

    // 4. Classe solta num Turbo Stream: varre e não deixa máscara no fim (mesmo com a classe).
    await page.evaluate(() => window.Turbo.renderStreamMessage(
      `<turbo-stream action="update" target="solto"><template><div id="s1" class="ss-skel-reveal">Do stream</div></template></turbo-stream>`))
    const ms = await page.evaluate((d) => new Promise((ok) => setTimeout(() => {
      const s = getComputedStyle(document.getElementById("s1")); ok(s.maskImage || s.webkitMaskImage) }, d)), DUR / 3)
    ok("solta: máscara no meio", /linear-gradient/.test(ms), ms)
    await page.waitForTimeout(DUR + 200)
    const mf = await page.evaluate(() => { const s = getComputedStyle(document.getElementById("s1")); return s.maskImage || s.webkitMaskImage })
    ok("solta: sem máscara no fim", mf === "none", mf)
    await ctx.close()
  }

  // 5. RTL: a animação ao contrário (da direita).
  {
    nav = `${nome} rtl`
    const { page, ctx } = await abre(browser, { dir: "rtl" })
    await page.waitForFunction(() => window.snap.varre)
    const r = await page.evaluate(() => window.snap.varre)
    ok("rtl: ss-skel-reveal-rtl", r.anim === "ss-skel-reveal-rtl", r.anim)
    ok("rtl: máscara no meio", /linear-gradient/.test(r.mask), r.mask)
    ok("rtl: a cópia com ss-skel-unveil-rtl", r.ghostAnim === "ss-skel-unveil-rtl", r.ghostAnim)
    await ctx.close()
  }

  // 6. Menos movimento (sistema e .ss-reduce-motion): troca direto, sem classe, cópia nem máscara.
  for (const [rotulo, opts] of [["prefers-reduced-motion", { reducedMotion: "reduce" }], [".ss-reduce-motion", { reduz: true }]]) {
    nav = `${nome} ${rotulo}`
    const { page, ctx } = await abre(browser, opts)
    await chegou(page, "varre")
    await page.waitForTimeout(30)
    const r = await estado(page, "varre")
    const log = await page.evaluate(() => window.classes.join(" "))
    ok("sem classe de revelação", !/ss-skel-(reveal|in)|ss-skel-ghost/.test(log + r.filhoCls), log)
    ok("sem máscara nem cópia", r.mask === "none" && !r.ghost && !r.revealing, JSON.stringify(r))
    await page.evaluate(() => window.Turbo.renderStreamMessage(
      `<turbo-stream action="update" target="solto"><template><div id="s1" class="ss-skel-reveal">Do stream</div></template></turbo-stream>`))
    await page.waitForSelector("#s1", { state: "attached" })
    const s = await page.evaluate(() => { const x = getComputedStyle(document.getElementById("s1")); return [x.animationName, x.maskImage || x.webkitMaskImage] })
    ok("solta: sem animação e sem máscara", s[0] === "none" && s[1] === "none", s.join(" "))
    await ctx.close()
  }

  await browser.close()
}

if (erros) { console.log(`${erros} falha(s)`); process.exit(1) }
console.log("ss_skeleton_reveal ok")
