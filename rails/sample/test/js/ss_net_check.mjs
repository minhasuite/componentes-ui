// v1.38.0: o aviso de erro de rede (ss_net_controller.js) num navegador de verdade (Chromium do Playwright), com o
// Turbo 8 e o Stimulus de verdade e a falha simulada pelo page.route (o fetch é rejeitado, como sem internet):
// envio de form que falha mostra um aviso só, o botão do ss-busy volta ao normal, "Tentar de novo" reenvia o mesmo
// form pelo mesmo botão, o × só fecha, evento marcado (ssNetHandled) não mostra nada, a resposta boa seguinte tira o
// aviso. (Visita de página que falha o próprio Turbo recarrega a URL fora dele, e o navegador mostra a
// página de sem conexão dele; o aviso vale para envio de form e frame.)
// Roda onde há os pacotes playwright, @hotwired/turbo e @hotwired/stimulus (o v1_38_0_web_test.rb chama quando acha;
// à mão, no container da suíte):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 @hotwired/turbo@8 @hotwired/stimulus@3 >/dev/null &&
//     ln -s /tmp/x/node_modules /node_modules && cd /w && node rails/sample/test/js/ss_net_check.mjs'
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { dirname, join } from "node:path"
import { createRequire } from "node:module"
import { chromium } from "playwright"

const here = dirname(fileURLToPath(import.meta.url))
const controllers = join(here, "../../../app/javascript/componentes_ui/controllers")
const require = createRequire(join(process.cwd(), "x.js"))
const pkg = (name) => dirname(require.resolve(`${name}/package.json`))
const turboJs = readFileSync(join(pkg("@hotwired/turbo"), "dist/turbo.es2017-esm.js"), "utf8")
const stimulusJs = readFileSync(join(pkg("@hotwired/stimulus"), "dist/stimulus.js"), "utf8")

const BASE = "http://ss-net.test"
const toast = `<template data-ss-net-toast><div class="ss-toast is-bad is-paused" role="alert" data-ss-net="" data-controller="ss-toast"
  data-ss-toast-sticky-value="true"><span class="ss-toast-msg">Sem conexão. Confira a internet.</span>
  <button type="button" class="ss-toast-action" data-ss-net-retry="">Tentar de novo</button>
  <button type="button" class="ss-toast-close" aria-label="Fechar aviso" data-action="ss-toast#close">×</button></div></template>`

const head = `<!doctype html><html lang="pt-BR"><head><meta charset="utf-8">
<script type="importmap">{"imports":{"@hotwired/stimulus":"/js/stimulus.js","@hotwired/turbo":"/js/turbo.js","componentes_ui/controllers/":"/c/"}}</script>
<script type="module">
  import * as Turbo from "@hotwired/turbo"
  import { Application } from "@hotwired/stimulus"
  import Net from "componentes_ui/controllers/ss_net_controller.js"
  import Busy from "componentes_ui/controllers/ss_busy_controller.js"
  import Toast, { ssToast } from "componentes_ui/controllers/ss_toast_controller.js"
  import SubmitConfirm from "componentes_ui/controllers/ss_submit_confirm_controller.js"
  window.ssToast = ssToast
  window.Turbo = Turbo
  const app = Application.start()
  app.register("ss-net", Net); app.register("ss-busy", Busy); app.register("ss-toast", Toast); app.register("ss-submit-confirm", SubmitConfirm)
  window.ready = true
</script></head>`

const home = `${head}<body><h1>Início</h1><p id="msg"></p>
<form id="f" action="/enviar" method="post">
  <input name="nome" value="Ana">
  <button id="outro" type="submit" name="acao" value="outro"><span>Outro</span></button>
  <button id="gerar" type="submit" name="acao" value="gerar" data-controller="ss-busy" data-ss-busy-label-value="Gerando…"><span>Gerar</span></button>
</form>
<div id="local"><form id="f2" action="/tratado" method="post"><button id="b2" type="submit">Enviar</button></form></div>
<form id="f3" action="/segredo" method="post" data-turbo="false" data-controller="ss-submit-confirm"
  data-ss-submit-confirm-message-value="O secret atual para de valer. Continuar?" data-ss-submit-confirm-tone-value="danger"><button id="b3" type="submit" name="op" value="girar">Gerar novo</button></form>
<div id="caixa" data-controller="ss-confirm-dialog"></div>
<script>window.answers = []; window.asked = []; document.getElementById("caixa").ssConfirm = (m, o) => { window.asked.push([m, o.tone]); return Promise.resolve(window.answers.shift()) }</script>
<turbo-frame id="quadro"><a id="ql" href="/quadro">Quadro</a></turbo-frame>
<div id="ss-toasts" class="ss-toasts" data-position="bottom-right">${toast}</div>
<script>document.getElementById("local").addEventListener("turbo:fetch-request-error", (e) => { e.ssNetHandled = true; window.localSaw = true })</script>
</body></html>`


let erros = 0
const ok = (nome, cond, extra = "") => { if (!cond) { erros++; console.log("FALHOU:", nome, extra) } }

const browser = await chromium.launch()
const page = await browser.newPage()
if (process.env.DEBUG) { page.on("console", (m) => console.log("console:", m.text())); page.on("pageerror", (e) => console.log("pageerror:", e.message)) }
const posts = []
let online = false
const html = (route, body, status = 200) => route.fulfill({ status, contentType: "text/html; charset=utf-8", body })
await page.route(`${BASE}/**`, async (route) => {
  const req = route.request()
  const path = new URL(req.url()).pathname
  if (path === "/js/turbo.js") return route.fulfill({ contentType: "text/javascript", body: turboJs })
  if (path === "/js/stimulus.js") return route.fulfill({ contentType: "text/javascript", body: stimulusJs })
  if (path.startsWith("/c/")) {
    const file = path.slice(3).replace(/(\.js)?$/, ".js")
    return route.fulfill({ contentType: "text/javascript", body: readFileSync(join(controllers, file), "utf8") })
  }
  if (path === "/") return html(route, home)
  if (path === "/enviar") {
    posts.push(req.postData())
  if (process.env.DEBUG) console.log("POST", online, req.postData())
    if (!online) return route.abort("internetdisconnected")
    return route.fulfill({ contentType: "text/vnd.turbo-stream.html; charset=utf-8",
      body: '<turbo-stream action="update" target="msg"><template>Chegou</template></turbo-stream>' })
  }
  if (path === "/segredo") { posts.push("segredo:" + req.postData()); return html(route, `<html lang="pt-BR"><body><h1>Segredo novo</h1></body></html>`) }
  if (path === "/tratado") return route.abort("internetdisconnected")
  if (path === "/quadro") return html(route, `<html><body><form id="f3" action="/segredo" method="post" data-turbo="false" data-controller="ss-submit-confirm"
  data-ss-submit-confirm-message-value="O secret atual para de valer. Continuar?" data-ss-submit-confirm-tone-value="danger"><button id="b3" type="submit" name="op" value="girar">Gerar novo</button></form>
<div id="caixa" data-controller="ss-confirm-dialog"></div>
<script>window.answers = []; window.asked = []; document.getElementById("caixa").ssConfirm = (m, o) => { window.asked.push([m, o.tone]); return Promise.resolve(window.answers.shift()) }</script>
<turbo-frame id="quadro">Quadro novo</turbo-frame></body></html>`)
  return route.fulfill({ status: 404, body: "" })
})

const nets = () => page.locator("#ss-toasts .ss-toast[data-ss-net]").count()
const settle = () => page.waitForTimeout(400)

await page.goto(`${BASE}/`)
await page.waitForFunction(() => window.ready)

// 1. O envio falha: um aviso, com o texto e o Tentar de novo; o botão do ss-busy volta ao normal.
await page.click("#gerar")
await page.waitForSelector("#ss-toasts .ss-toast[data-ss-net]")
await settle()
ok("um aviso", (await nets()) === 1, String(await nets()))
ok("texto Sem conexão", (await page.textContent("#ss-toasts .ss-toast[data-ss-net] .ss-toast-msg")).includes("Sem conexão"))
ok("Tentar de novo", (await page.textContent("[data-ss-net-retry]")).trim() === "Tentar de novo")
const btn = await page.evaluate(() => {
  const b = document.getElementById("gerar")
  return { busy: b.getAttribute("aria-busy"), dis: b.getAttribute("aria-disabled"), disabled: b.disabled, text: b.textContent.trim(), form: document.getElementById("f").getAttribute("aria-busy") }
})
ok("botão sem aria-busy", btn.busy === null, JSON.stringify(btn))
ok("botão sem aria-disabled", btn.dis === null, JSON.stringify(btn))
ok("botão habilitado", btn.disabled === false, JSON.stringify(btn))
ok("botão com o texto de antes", btn.text === "Gerar", JSON.stringify(btn))
ok("form sem aria-busy", btn.form === null, JSON.stringify(btn))
ok("mandou pelo Gerar", (posts[0] || "").includes("acao=gerar"), posts[0])

// 2. Falhou de novo: continua um aviso só, sem empilhar.
await page.click("#gerar")
await settle()
ok("sem empilhar", (await nets()) === 1, String(await nets()))
ok("dois envios até aqui", posts.length === 2, String(posts.length))

// 3. O × só fecha: nenhum envio a mais.
await page.click("#ss-toasts .ss-toast[data-ss-net] .ss-toast-close")
await settle()
ok("× fecha", (await nets()) === 0, String(await nets()))
ok("× não reenvia", posts.length === 2, String(posts.length))

// 4. Evento tratado no lugar (ssNetHandled): nada do global.
await page.click("#b2")
await settle()
ok("o local viu", await page.evaluate(() => window.localSaw === true))
ok("tratado não mostra", (await nets()) === 0, String(await nets()))

// 5. A próxima resposta boa (o frame) tira o aviso.
await page.click("#gerar")
await page.waitForSelector("#ss-toasts .ss-toast[data-ss-net]")
await page.click("#ql")
await page.waitForSelector("turbo-frame#quadro:has-text('Quadro novo')")
await page.waitForTimeout(600)
ok("resposta boa tira o aviso", (await nets()) === 0, String(await nets()))
ok("não reenviou sozinho", posts.length === 3, String(posts.length))

// 6. Tentar de novo reenvia o mesmo form pelo mesmo botão, só no clique.
await page.click("#gerar")
await page.waitForSelector("#ss-toasts .ss-toast[data-ss-net]")
online = true
await page.waitForTimeout(300)
ok("não reenvia sozinho", posts.length === 4, String(posts.length))
await page.click("[data-ss-net-retry]")
await page.waitForSelector("#msg:has-text('Chegou')")
await page.waitForTimeout(600)
ok("reenviou uma vez", posts.length === 5, String(posts.length))
ok("reenviou pelo Gerar com os campos", (posts[4] || "").includes("acao=gerar") && posts[4].includes("nome=Ana"), posts[4])
ok("sem aviso depois", (await nets()) === 0, String(await nets()))

// 7. ssToast por JS (o lugar do alert()): aviso de erro na pilha, fica até fechar.
await page.goto(`${BASE}/`)
await page.waitForFunction(() => window.ready)
await page.evaluate(() => window.ssToast("Não deu para salvar.", { tone: "bad" }))
await page.waitForTimeout(300)
ok("ssToast de erro", await page.locator("#ss-toasts .ss-toast.is-bad[role=alert][data-ss-toast-sticky-value=true] .ss-toast-msg").textContent() === "Não deu para salvar.")
await page.waitForTimeout(5600)
ok("erro fica até fechar", (await page.locator("#ss-toasts .ss-toast.is-bad:not([data-ss-net])").count()) === 1)
await page.click("#ss-toasts .ss-toast.is-bad .ss-toast-close")

// 8. ss-submit-confirm num form fora do Turbo: Voltar não envia; OK envia pelo mesmo botão, uma vez.
posts.length = 0
await page.evaluate(() => { window.answers.push(false) })
await page.click("#b3")
await page.waitForTimeout(300)
ok("perguntou com o tom de perigo", JSON.stringify(await page.evaluate(() => window.asked)) === JSON.stringify([["O secret atual para de valer. Continuar?", "danger"]]))
ok("Voltar não envia", posts.length === 0, JSON.stringify(posts))
await page.evaluate(() => { window.answers.push(true) })
await page.click("#b3")
await page.waitForSelector("h1:has-text('Segredo novo')")
ok("OK envia pelo botão", JSON.stringify(posts) === JSON.stringify(["segredo:op=girar"]), JSON.stringify(posts))

await browser.close()
if (erros) { console.log(`${erros} falha(s)`); process.exit(1) }
console.log("ss_net ok")
