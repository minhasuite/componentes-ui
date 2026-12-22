// v1.84.0: a troca de tema que se espalha em círculo a partir do botão (ss_theme_controller.js + v09_acabamento.css),
// num navegador de verdade (Chromium do Playwright, com View Transitions) e o Stimulus de verdade: origem no centro do
// botão (também pelo teclado), origem no centro da janela sem evento, raio até o canto mais distante, duração e curva
// dos tokens, marca data-ss-theme-reveal só durante a troca (e não presa com clique repetido), paleta/OLED/"Auto" sem
// mudar o brilho sem círculo, reduced-motion sem view transition e navegador sem startViewTransition trocando direto.
// Roda onde há os pacotes playwright e @hotwired/stimulus (o v1_84_0_web_test.rb chama quando acha; à mão, no
// container da suíte):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 @hotwired/stimulus@3 >/dev/null &&
//     ln -s /tmp/x/node_modules /node_modules && cd /w && node rails/sample/test/js/ss_theme_reveal_check.mjs'
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { dirname, join } from "node:path"
import { createRequire } from "node:module"
import { chromium } from "playwright"

const here = dirname(fileURLToPath(import.meta.url))
const controllers = join(here, "../../../app/javascript/componentes_ui/controllers")
const css = readFileSync(join(here, "../../../app/assets/tailwind/componentes_ui/v09_acabamento.css"), "utf8")
  .split("[data-privacy")[0] // só as regras de view transition do topo
const require = createRequire(join(process.cwd(), "x.js"))
const pkg = (name) => dirname(require.resolve(`${name}/package.json`))
const stimulusJs = readFileSync(join(pkg("@hotwired/stimulus"), "dist/stimulus.js"), "utf8")

const BASE = "http://ss-theme.test"
const page0 = (semVT) => `<!doctype html><html lang="pt-BR"><head><meta charset="utf-8">
<style>:root { --ss-dur-long: .4s; --ss-ease-standard: cubic-bezier(.2, 0, 0, 1); color-scheme: light; }
[data-theme=dark] { color-scheme: dark; background: #111; } body { margin: 0; height: 100vh; }
#toggle { position: absolute; left: 100px; top: 50px; width: 40px; height: 20px; }
${css}</style>
<script type="importmap">{"imports":{"@hotwired/stimulus":"/js/stimulus.js","componentes_ui/controllers/":"/c/"}}</script>
<script type="module">
  ${semVT ? "delete Document.prototype.startViewTransition; delete document.startViewTransition" : ""}
  window.erros = []
  window.addEventListener("error", (e) => window.erros.push(e.message))
  window.addEventListener("unhandledrejection", (e) => window.erros.push(String(e.reason)))
  window.anims = []
  window.vts = 0
  window.marcas = []
  const animate = Element.prototype.animate
  Element.prototype.animate = function (k, o) {
    if (o && o.pseudoElement) window.anims.push({ k, o, marca: document.documentElement.dataset.ssThemeReveal })
    return animate.call(this, k, o)
  }
  if (document.startViewTransition) {
    const svt = document.startViewTransition.bind(document)
    document.startViewTransition = (cb) => { window.vts++; window.marcas.push(document.documentElement.dataset.ssThemeReveal || null); return svt(cb) }
  }
  window.mudou = 0
  window.addEventListener("ss-theme:change", () => window.mudou++)
  import { Application } from "@hotwired/stimulus"
  import Theme from "componentes_ui/controllers/ss_theme_controller.js"
  const app = Application.start()
  app.register("ss-theme", Theme)
  window.ctrl = () => app.getControllerForElementAndIdentifier(document.getElementById("sw"), "ss-theme")
  window.ready = true
</script></head><body>
<div id="sw" data-controller="ss-theme">
  <button id="toggle" type="button" data-action="ss-theme#toggle">Tema</button>
  <button id="escuro" type="button" data-action="ss-theme#set" data-ss-theme-theme-param="dark" aria-pressed="false">Escuro</button>
  <button id="claro" type="button" data-action="ss-theme#set" data-ss-theme-theme-param="light" aria-pressed="false">Claro</button>
  <button id="auto" type="button" data-action="ss-theme#set" data-ss-theme-theme-param="system" aria-pressed="false">Auto</button>
  <button id="oled" type="button" data-action="ss-theme#set" data-ss-theme-theme-param="dark" data-ss-theme-oled-param="true" aria-pressed="false">OLED</button>
  <button id="pal" type="button" data-action="ss-theme#set" data-ss-theme-palette-param="eucalipto" aria-pressed="false">Eucalipto</button>
</div></body></html>`

let erros = 0
const ok = (nome, cond, extra = "") => { if (!cond) { erros++; console.log("FALHOU:", nome, extra) } }
const perto = (a, b, tol = 1) => Math.abs(a - b) <= tol

const browser = await chromium.launch()

async function abre({ semVT = false, ...opts } = {}) {
  const ctx = await browser.newContext({ viewport: { width: 1000, height: 600 }, colorScheme: "light", ...opts })
  const page = await ctx.newPage()
  if (process.env.DEBUG) { page.on("console", (m) => console.log("console:", m.text())); page.on("pageerror", (e) => console.log("pageerror:", e.message)) }
  await page.route(`${BASE}/**`, async (route) => {
    const path = new URL(route.request().url()).pathname
    if (path === "/js/stimulus.js") return route.fulfill({ contentType: "text/javascript", body: stimulusJs })
    if (path.startsWith("/c/")) {
      const file = path.slice(3).replace(/(\.js)?$/, ".js")
      return route.fulfill({ contentType: "text/javascript", body: readFileSync(join(controllers, file), "utf8") })
    }
    return route.fulfill({ contentType: "text/html; charset=utf-8", body: page0(semVT) })
  })
  await page.goto(`${BASE}/`)
  await page.waitForFunction(() => window.ready && window.ctrl())
  await page.evaluate(() => localStorage.clear())
  return { page, ctx }
}
const estado = (page) => page.evaluate(() => ({
  theme: document.documentElement.dataset.theme || null,
  marca: document.documentElement.dataset.ssThemeReveal || null,
  anims: window.anims, vts: window.vts, marcas: window.marcas, mudou: window.mudou, erros: window.erros,
}))
const circulo = (s) => s.match(/circle\(([\d.]+)px at ([\d.]+)px ([\d.]+)px\)/).slice(1).map(Number)

// 1. Clique no toggle: o círculo parte do centro do botão (120, 60) e vai até o canto mais distante (1000, 600).
{
  const { page, ctx } = await abre()
  await page.click("#toggle")
  await page.waitForTimeout(80)
  let s = await estado(page)
  ok("marca durante a troca", s.marca !== null, JSON.stringify(s))
  ok("marca posta antes do startViewTransition", s.marcas[0] !== null, JSON.stringify(s.marcas))
  await page.waitForTimeout(700)
  s = await estado(page)
  ok("virou escuro", s.theme === "dark", JSON.stringify(s))
  ok("uma animação de clip-path", s.anims.length === 1, JSON.stringify(s.anims))
  const a = s.anims[0]
  ok("no ::view-transition-new(root)", a?.o.pseudoElement === "::view-transition-new(root)", JSON.stringify(a))
  const [r0, x0, y0] = circulo(a.k.clipPath[0]), [r1, x1, y1] = circulo(a.k.clipPath[1])
  ok("começa em 0 no centro do botão", r0 === 0 && perto(x0, 120) && perto(y0, 60), a.k.clipPath[0])
  ok("termina no canto mais distante", perto(x1, 120) && perto(y1, 60) && perto(r1, Math.hypot(880, 540)), a.k.clipPath[1])
  ok("duração do --ss-dur-long", a.o.duration === 400, JSON.stringify(a.o))
  ok("curva do --ss-ease-standard", /cubic-bezier\(\s*\.2,\s*0,\s*0,\s*1\)/.test(a.o.easing), a.o.easing)
  ok("marca sai no fim", s.marca === null, JSON.stringify(s))
  ok("ss-theme:change disparado", s.mudou === 1, JSON.stringify(s))
  ok("aria-pressed do Escuro", await page.getAttribute("#escuro", "aria-pressed") === "true")
  // Escuro → claro: o mesmo círculo, também a partir do botão.
  await page.click("#toggle")
  await page.waitForTimeout(700)
  s = await estado(page)
  ok("voltou ao claro", s.theme === "light", JSON.stringify(s))
  ok("escuro → claro também em círculo", s.anims.length === 2 && perto(circulo(s.anims[1].k.clipPath[0])[1], 120), JSON.stringify(s.anims))
  // Pelo teclado (Enter no botão): a origem continua no centro do botão, não em (0, 0).
  await page.focus("#toggle")
  await page.keyboard.press("Enter")
  await page.waitForTimeout(700)
  s = await estado(page)
  ok("teclado: origem no botão", s.anims.length === 3 && perto(circulo(s.anims[2].k.clipPath[0])[1], 120), JSON.stringify(s.anims[2]))
  ok("sem erro no console", s.erros.length === 0, JSON.stringify(s.erros))
  await ctx.close()
}

// 2. Sem evento (chamada por script): do centro da janela.
{
  const { page, ctx } = await abre()
  await page.evaluate(() => window.ctrl().set({ params: { theme: "dark" } }))
  await page.waitForTimeout(700)
  const s = await estado(page)
  const [, x, y] = circulo(s.anims[0]?.k.clipPath[0] || "")
  ok("sem evento: centro da janela", perto(x, 500) && perto(y, 300), JSON.stringify(s.anims))
  ok("sem evento: raio até o canto", perto(circulo(s.anims[0].k.clipPath[1])[0], Math.hypot(500, 300)))
  await ctx.close()
}

// 3. Paleta, OLED a partir do escuro e "Auto" sem mudar o brilho: cruzamento de sempre, sem marca e sem círculo.
{
  const { page, ctx } = await abre()
  await page.click("#pal")
  await page.waitForTimeout(500)
  await page.click("#auto") // sistema claro, tela clara: não muda o brilho
  await page.waitForTimeout(500)
  let s = await estado(page)
  ok("paleta trocada", await page.evaluate(() => document.documentElement.dataset.palette) === "eucalipto")
  ok("paleta e Auto sem círculo", s.anims.length === 0 && s.vts === 2 && s.marcas.every((m) => m === null), JSON.stringify(s))
  ok("aria-pressed do Auto", await page.getAttribute("#auto", "aria-pressed") === "true")
  await page.click("#escuro")
  await page.waitForTimeout(700)
  await page.click("#oled")
  await page.waitForTimeout(500)
  s = await estado(page)
  ok("escuro em círculo, OLED sem", s.anims.length === 1 && s.vts === 4 && s.marcas[3] === null, JSON.stringify(s))
  ok("OLED ligado", await page.evaluate(() => document.documentElement.dataset.oled === ""))
  ok("sem erro", s.erros.length === 0, JSON.stringify(s.erros))
  await ctx.close()
}

// 4. Clique repetido durante a animação: termina no último tema e a marca não fica presa.
{
  const { page, ctx } = await abre()
  await page.click("#toggle")
  await page.waitForTimeout(60)
  await page.click("#toggle")
  await page.waitForTimeout(40)
  await page.click("#toggle")
  await page.waitForTimeout(900)
  const s = await estado(page)
  ok("repetido: terminou no escuro (3 trocas)", s.theme === "dark", JSON.stringify(s))
  ok("repetido: marca não ficou presa", s.marca === null, JSON.stringify(s))
  ok("repetido: sem erro", s.erros.length === 0, JSON.stringify(s.erros))
  await ctx.close()
}

// 5. Menos movimento: troca direto, sem view transition e sem animação.
{
  const { page, ctx } = await abre({ reducedMotion: "reduce" })
  await page.click("#toggle")
  const s = await estado(page)
  ok("reduced-motion: trocou na hora", s.theme === "dark", JSON.stringify(s))
  ok("reduced-motion: sem view transition nem círculo", s.vts === 0 && s.anims.length === 0 && s.marca === null, JSON.stringify(s))
  ok("reduced-motion: ss-theme:change", s.mudou === 1)
  await ctx.close()
}

// 6. Navegador sem View Transitions: troca direto, sem erro.
{
  const { page, ctx } = await abre({ semVT: true })
  ok("sem startViewTransition mesmo", await page.evaluate(() => !document.startViewTransition))
  await page.click("#toggle")
  await page.click("#pal")
  const s = await estado(page)
  ok("sem VT: trocou", s.theme === "dark" && s.marca === null, JSON.stringify(s))
  ok("sem VT: ss-theme:change", s.mudou === 2, JSON.stringify(s))
  ok("sem VT: aria-pressed", await page.getAttribute("#escuro", "aria-pressed") === "true")
  ok("sem VT: sem erro", s.erros.length === 0, JSON.stringify(s.erros))
  await ctx.close()
}

await browser.close()
if (erros) { console.log(`${erros} falha(s)`); process.exit(1) }
console.log("ss_theme_reveal_check: tudo certo")
