// v1.54.0: o ss-chat com anexo e com o envio feito pelo produto (transport "event") num navegador de verdade
// (Chromium do Playwright), com o Turbo 8 e o Stimulus de verdade: o evento ss-chat:submit leva o texto e os
// arquivos, nada vai pelo Turbo, a bolha da pessoa e o "pensando" entram, o anexo aparece e sai, só o anexo também
// envia, vazio não envia, o atalho do ss-assistant passa pelo mesmo caminho, a bolha da IA tira o "pensando"; com
// "turbo", cancelar o evento segura o envio e não cancelar envia como antes.
// Roda onde há os pacotes playwright, @hotwired/turbo e @hotwired/stimulus (o v1_54_0_web_test.rb chama quando acha;
// à mão, no container da suíte):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 @hotwired/turbo@8 @hotwired/stimulus@3 >/dev/null &&
//     ln -s /tmp/x/node_modules /node_modules && cd /w && node rails/sample/test/js/ss_chat_event_check.mjs'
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

const BASE = "http://ss-chat.test"
const head = `<!doctype html><html lang="pt-BR"><head><meta charset="utf-8">
<script type="importmap">{"imports":{"@hotwired/stimulus":"/js/stimulus.js","@hotwired/turbo":"/js/turbo.js","componentes_ui/controllers/":"/c/"}}</script>
<script type="module">
  import * as Turbo from "@hotwired/turbo"
  import { Application } from "@hotwired/stimulus"
  import Chat from "componentes_ui/controllers/ss_chat_controller.js"
  import Assistant from "componentes_ui/controllers/ss_assistant_controller.js"
  const app = Application.start()
  app.register("ss-chat", Chat); app.register("ss-assistant", Assistant)
  window.ready = true
</script></head>`

const chat = (id, transport, url) => `<section id="${id}" class="ss-chat-panel" data-controller="ss-chat" data-ss-chat-echo-value="true" data-ss-chat-transport-value="${transport}">
  <div class="ss-chat" id="${id}-messages" role="log" data-ss-chat-target="log"><div class="ss-chat-empty" data-ss-chat-target="empty">
    <button type="button" class="ss-chip" data-action="ss-assistant#pick" data-ss-assistant-prompt-param="Saldo projetado">Saldo projetado</button></div></div>
  <span class="ss-thinking" role="status" data-ss-chat-target="thinking" hidden><i></i><i></i><i></i></span>
  <div class="ss-chat-file" data-ss-chat-target="attachment" hidden><span data-ss-chat-target="fileName"></span>
    <button type="button" class="ss-icon-btn is-sm" data-action="ss-chat#unattach">x</button></div>
  <form class="ss-chat-form" action="${url}" method="post" enctype="multipart/form-data" novalidate ${transport === "event" ? 'data-turbo="false"' : ""}
        data-ss-chat-target="form" data-action="submit->ss-chat#sending${transport === "event" ? "" : " turbo:submit-end->ss-chat#sent"}">
    <div class="ss-field ss-icon-btn ss-file-btn"><label for="${id}-file">clipe</label>
      <input type="file" id="${id}-file" name="files[]" data-ss-chat-target="file" data-action="change->ss-chat#picked"></div>
    <textarea id="${id}-input" name="message" class="ss-input ss-chat-input" data-ss-chat-target="input" data-action="keydown->ss-chat#key input->ss-chat#grow"></textarea>
    <button type="submit" id="${id}-send" class="ss-chat-send" data-ss-chat-target="send">Enviar</button>
  </form></section>`

const home = `${head}<body>
<div class="ss-assistant" data-controller="ss-assistant">${chat("ev", "event", "#")}</div>
${chat("tb", "turbo", "/mensagem")}
<script>
  window.got = []
  document.getElementById("ev").addEventListener("ss-chat:submit", (e) =>
    window.got.push({ text: e.detail.text, files: e.detail.files.map((f) => f.name), form: e.detail.form.tagName }))
  window.cancelTurbo = true
  document.getElementById("tb").addEventListener("ss-chat:submit", (e) => { window.tbCount = (window.tbCount || 0) + 1; if (window.cancelTurbo) e.preventDefault() })
</script></body></html>`

let erros = 0
const ok = (nome, cond, extra = "") => { if (!cond) { erros++; console.log("FALHOU:", nome, extra) } }

const browser = await chromium.launch()
const page = await browser.newPage()
if (process.env.DEBUG) { page.on("console", (m) => console.log("console:", m.text())); page.on("pageerror", (e) => console.log("pageerror:", e.message)) }
const posts = []
await page.route(`${BASE}/**`, async (route) => {
  const req = route.request()
  const path = new URL(req.url()).pathname
  if (path === "/js/turbo.js") return route.fulfill({ contentType: "text/javascript", body: turboJs })
  if (path === "/js/stimulus.js") return route.fulfill({ contentType: "text/javascript", body: stimulusJs })
  if (path.startsWith("/c/")) {
    const file = path.slice(3).replace(/(\.js)?$/, ".js")
    return route.fulfill({ contentType: "text/javascript", body: readFileSync(join(controllers, file), "utf8") })
  }
  if (path === "/") return route.fulfill({ contentType: "text/html; charset=utf-8", body: home })
  if (req.method() === "POST") {
    posts.push(path)
    return route.fulfill({ contentType: "text/vnd.turbo-stream.html; charset=utf-8",
      body: '<turbo-stream action="append" target="tb-messages"><template><div class="ss-bubble is-ai" data-from="ai"><p>Ok</p></div></template></turbo-stream>' })
  }
  return route.fulfill({ status: 404, body: "" })
})
const settle = () => page.waitForTimeout(300)
const got = () => page.evaluate(() => window.got)

await page.goto(`${BASE}/`)
await page.waitForFunction(() => window.ready)
await settle()

// 1. Vazio não envia.
await page.click("#ev-send")
await settle()
ok("vazio não dispara", (await got()).length === 0, JSON.stringify(await got()))

// 2. Atalho (ss-assistant#pick): evento com o texto, sem POST, eco, sem o vazio, pensando.
await page.click("#ev .ss-chip")
await settle()
let g = await got()
ok("atalho dispara o evento", g.length === 1 && g[0].text === "Saldo projetado" && g[0].files.length === 0 && g[0].form === "FORM", JSON.stringify(g))
ok("nada pelo Turbo", posts.length === 0, JSON.stringify(posts))
ok("eco da pessoa", (await page.locator("#ev-messages .ss-bubble.is-me[data-echo]").count()) === 1)
ok("o vazio saiu", (await page.locator("#ev-messages .ss-chat-empty").count()) === 0)
ok("pensando", await page.evaluate(() => !document.querySelector("#ev .ss-thinking").hidden))
ok("campo limpo", (await page.inputValue("#ev-input")) === "")
ok("página não saiu", page.url() === `${BASE}/`, page.url())

// 3. A bolha da IA chega no log: o pensando sai.
await page.evaluate(() => { const b = document.createElement("div"); b.className = "ss-bubble is-ai is-failed"; document.getElementById("ev-messages").append(b) })
await settle()
ok("bolha da IA tira o pensando", await page.evaluate(() => document.querySelector("#ev .ss-thinking").hidden))

// 4. Anexo: escolher mostra o nome; o × tira.
await page.setInputFiles("#ev-file", { name: "cupom.jpg", mimeType: "image/jpeg", buffer: Buffer.from("x") })
await settle()
ok("nome do anexo", !(await page.evaluate(() => document.querySelector("#ev .ss-chat-file").hidden)) &&
  (await page.textContent("#ev [data-ss-chat-target=fileName]")) === "cupom.jpg")
await page.click("#ev .ss-chat-file button")
await settle()
ok("× tira o anexo", await page.evaluate(() => document.querySelector("#ev .ss-chat-file").hidden && document.getElementById("ev-file").files.length === 0))

// 5. Só o anexo envia (Enter no campo vazio também), com o arquivo no detail e no eco; depois a linha some.
await page.setInputFiles("#ev-file", { name: "nota.pdf", mimeType: "application/pdf", buffer: Buffer.from("x") })
await page.focus("#ev-input")
await page.keyboard.press("Enter")
await settle()
g = await got()
ok("só anexo envia", g.length === 2 && g[1].text === "" && JSON.stringify(g[1].files) === '["nota.pdf"]', JSON.stringify(g))
ok("eco com o arquivo", (await page.locator("#ev-messages .ss-bubble.is-me .ss-bubble-file", { hasText: "nota.pdf" }).count()) === 1)
ok("anexo limpo depois", await page.evaluate(() => document.querySelector("#ev .ss-chat-file").hidden && document.getElementById("ev-file").files.length === 0))

// 6. Texto + anexo.
await page.fill("#ev-input", "Lança este")
await page.setInputFiles("#ev-file", { name: "c.png", mimeType: "image/png", buffer: Buffer.from("x") })
await page.click("#ev-send")
await settle()
g = await got()
ok("texto e anexo", g.length === 3 && g[2].text === "Lança este" && g[2].files[0] === "c.png", JSON.stringify(g))
ok("ainda sem POST", posts.length === 0, JSON.stringify(posts))

// 7. Turbo: cancelar o evento segura o envio; sem cancelar, envia como antes e a resposta tira o pensando.
await page.fill("#tb-input", "Oi")
await page.click("#tb-send")
await settle()
ok("cancelado não envia", posts.length === 0 && (await page.evaluate(() => window.tbCount)) === 1, JSON.stringify(posts))
await page.evaluate(() => { window.cancelTurbo = false })
await page.fill("#tb-input", "Oi de novo")
await page.click("#tb-send")
await page.waitForSelector("#tb-messages .ss-bubble.is-ai")
await settle()
ok("Turbo envia", JSON.stringify(posts) === '["/mensagem"]', JSON.stringify(posts))
ok("Turbo: pensando sai com a resposta", await page.evaluate(() => document.querySelector("#tb .ss-thinking").hidden))

await browser.close()
if (erros) { console.log(`${erros} falha(s)`); process.exit(1) }
console.log("ss_chat_event ok")
