// v1.112.2: o título que se decifra (Ss::ScrambleTextComponent(mono: false), o h1 da entrada) num navegador de verdade
// (Chromium do Playwright, relógio falso), com o CSS da gem (v1890_scramble_web.css) e o controller de verdade sobre um
// Controller mínimo. A frase começa em duas linhas (a fonte de reserva, mais larga, na 1ª visita) e, no meio da
// animação, passa a caber em uma (a fonte web que chegou): no quadro seguinte as letras da camada seguem as caixas do
// texto final, numa linha só, sem a linha a mais por cima do subtítulo. Depois a largura muda (janela mais estreita) e
// a camada acompanha de novo. No fim a camada sai e o texto fica pronto.
// Roda onde há o pacote playwright (o v1_112_2_web_test.rb chama quando acha; à mão, no container da suíte):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 >/dev/null && ln -s /tmp/x/node_modules /node_modules && cd /w && node rails/sample/test/js/ss_scramble_reflow_check.mjs'
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { dirname, join } from "node:path"
import { chromium } from "playwright"

const here = dirname(fileURLToPath(import.meta.url))
const gem = join(here, "../../../app")
const src = readFileSync(join(gem, "javascript/componentes_ui/controllers/ss_scramble_text_controller.js"), "utf8")
  .replace(/^import .*$/gm, "")
  .replace("export const GLYPHS", "const GLYPHS")
  .replace("export default class extends Controller", "window.Scramble = class extends Controller")
const css = readFileSync(join(gem, "assets/tailwind/componentes_ui/v1890_scramble_web.css"), "utf8")

const shim = `
const inView = (el, { onEnter }) => { onEnter(); return () => {} }
class Controller {
  constructor(el) {
    this.element = el
    this.phrasesValue = JSON.parse(el.dataset.ssScrambleTextPhrasesValue)
    this.durationValue = 1200
    this.pauseValue = 2400
    this.loopValue = false
    this.monoValue = el.dataset.ssScrambleTextMonoValue !== "false"
    this.onceValue = false
    this.outTarget = el.querySelector("[data-ss-scramble-text-target=out]")
    this.srTarget = el.querySelector("[data-ss-scramble-text-target=sr]")
    this.hasOutTarget = !!this.outTarget
    this.hasSrTarget = !!this.srTarget
  }
}`

const html = `<!doctype html><html><head><meta charset="utf-8"><style>:root { --accent: #5a45e8; --success: #0b7a53; --warn: #9a6700; --danger: #b8324a; }
.ss-sr { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); }
${css}</style></head><body style="margin: 20px">
<h1 id="t" class="ss-scramble ss-scramble--inherit" style="width: 300px; margin: 0; font: 700 44px/1.1 serif"
    data-controller="ss-scramble-text" data-ss-scramble-text-phrases-value='["Crie a sua senha"]' data-ss-scramble-text-mono-value="false">
  <span class="ss-scramble-out" aria-hidden="true" data-ss-scramble-text-target="out">Crie a sua senha</span><span class="ss-sr" data-ss-scramble-text-target="sr">Crie a sua senha</span></h1>
<p id="sub" style="margin: 0; font: 16px sans-serif">o subtítulo logo abaixo</p>
<script>${shim}\n${src}
window.go = () => new Scramble(document.getElementById("t")).connect()
</script></body></html>`

const falhas = []
const ok = (cond, msg) => { console.log(`${cond ? "ok " : "ERR"} ${msg}`); if (!cond) falhas.push(msg) }

// As letras da camada contra as caixas do texto final (Range), e as linhas de cada um.
const conferir = (page) => page.evaluate(() => {
  const h = document.getElementById("t")
  const out = h.querySelector(".ss-scramble-out")
  const layer = h.querySelector(".ss-scramble-layer")
  const node = out.firstChild
  const range = document.createRange()
  const text = node.textContent
  const glyphs = layer ? [...layer.children].map((g) => g.getBoundingClientRect()) : []
  const boxes = []
  for (let k = 0; k < text.length; k++) {
    if (/\s/.test(text[k])) continue
    range.setStart(node, k); range.setEnd(node, k + 1)
    boxes.push(range.getBoundingClientRect())
  }
  let pior = 0
  boxes.forEach((b, i) => { const g = glyphs[i]; if (g) pior = Math.max(pior, Math.abs(g.left - b.left), Math.abs(g.top - b.top)) })
  const linhas = (rs) => new Set(rs.map((r) => Math.round(r.top))).size
  return { layer: !!layer, glifos: glyphs.length, caixas: boxes.length, pior: Math.round(pior * 10) / 10,
           linhasTexto: out.getClientRects().length, linhasCamada: linhas(glyphs),
           fundoCamada: Math.round(Math.max(0, ...glyphs.map((g) => g.bottom))), topoSub: Math.round(document.getElementById("sub").getBoundingClientRect().top) }
})

const browser = await chromium.launch()
try {
  const page = await browser.newPage({ viewport: { width: 800, height: 400 } })
  await page.clock.install()
  await page.setContent(html)
  await page.evaluate(() => window.go())
  await page.clock.runFor(16)
  let m = await conferir(page)
  ok(m.layer && m.linhasTexto === 2 && m.linhasCamada === 2 && m.pior <= 1, `1º quadro, fonte de reserva: duas linhas no texto e na camada (${JSON.stringify(m)})`)

  // A fonte web chega no meio: a frase passa a caber numa linha.
  await page.evaluate(() => { document.getElementById("t").style.fontSize = "28px" })
  await page.clock.runFor(130)
  m = await conferir(page)
  ok(m.layer && m.linhasTexto === 1, `a fonte chegou: o texto final cabe numa linha (${m.linhasTexto})`)
  ok(m.linhasCamada === 1, `a camada também fica numa linha, sem a linha a mais (${m.linhasCamada})`)
  ok(m.pior <= 1, `cada letra da camada na caixa da letra final (desvio ${m.pior}px)`)
  ok(m.fundoCamada <= m.topoSub + 1, `nada da camada por cima do subtítulo (${m.fundoCamada} ≤ ${m.topoSub})`)

  // A janela estreita no meio: mais linhas, e a camada acompanha.
  await page.evaluate(() => { document.getElementById("t").style.width = "120px" })
  await page.clock.runFor(130)
  m = await conferir(page)
  ok(m.layer && m.linhasTexto >= 2 && m.linhasCamada === m.linhasTexto && m.pior <= 1,
     `largura menor no meio: a camada segue as ${m.linhasTexto} linhas do texto (desvio ${m.pior}px)`)

  // No fim a camada sai e o texto fica pronto e visível.
  await page.clock.runFor(1500)
  const fim = await page.evaluate(() => {
    const h = document.getElementById("t")
    return { layer: !!h.querySelector(".ss-scramble-layer"), scrambling: h.classList.contains("is-scrambling"), texto: h.querySelector(".ss-scramble-out").textContent }
  })
  ok(!fim.layer && !fim.scrambling && fim.texto === "Crie a sua senha", `fim: pronto, sem camada (${JSON.stringify(fim)})`)
} finally {
  await browser.close()
}
if (falhas.length) { console.log(`\n${falhas.length} falha(s)`); process.exit(1) }
console.log("\nSCRAMBLE REFLOW OK")
