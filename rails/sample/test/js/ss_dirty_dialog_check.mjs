// v1.39.0: o ss-dirty no próprio <form> (ss_form_with(dirty: true)) e o Ss::DialogComponent que pergunta antes de
// fechar, num navegador de verdade (Chromium do Playwright) com o Stimulus de verdade. A caixa da suíte
// (Ss::ConfirmDialogComponent) é um dublê que anota a pergunta e responde o que o teste mandar.
// Roda onde há os pacotes playwright e @hotwired/stimulus (o v1_39_0_web_test.rb chama quando acha; à mão):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 @hotwired/stimulus@3 >/dev/null && ln -s /tmp/x/node_modules /node_modules &&
//     cd /w && node rails/sample/test/js/ss_dirty_dialog_check.mjs'
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { createRequire } from "node:module"
import { dirname, join } from "node:path"
import { chromium } from "playwright"

const here = dirname(fileURLToPath(import.meta.url))
const require = createRequire(join(process.cwd(), "x.js"))
const stimulus = readFileSync(require.resolve("@hotwired/stimulus/dist/stimulus.umd.js"), "utf8")
const ctrl = (file, name) => readFileSync(join(here, "../../../app/javascript/componentes_ui/controllers", file), "utf8")
  .replace(/^import .*$/gm, "")
  .replace("export default class extends Controller", `window.${name} = class extends Stimulus.Controller`)

const form = (id, extra = "") => `
<form id="${id}" data-controller="ss-validate-fake ss-dirty" data-ss-dirty-message-value="Sair?" ${extra}>
  <input name="nome" value="Carteira"><input name="banco" value="">
  <input name="mascara" data-mask-on-connect>
  <div class="ss-form-actions"><button type="button" id="${id}-cancel" data-ss-dialog-dismiss data-ss-dirty-discard>Cancelar</button>
  <button type="button" id="${id}-other" data-ss-dialog-dismiss>Fechar</button><button id="${id}-save">Salvar</button></div>
</form>`

const dialog = (id, body) => `
<dialog id="${id}" data-controller="ss-dialog" data-ss-dialog-discard-message-value="Descartar?"
  data-action="click->ss-dialog#backdrop click->ss-dialog#closer">
  <header><form method="dialog"><button id="${id}-x" data-action="ss-dialog#close">X</button></form></header>
  <div>${body}</div>
</dialog>`

const html = `<!doctype html><body style="min-height:900px">
<div id="box" data-controller="ss-confirm-dialog"></div>
${dialog("d1", form("f1"))}
${dialog("d2", form("f2", 'data-ss-dirty-start-value="true"'))}
<div id="page">${form("p1")}</div>
</body>`

const fail = []
const check = (ok, msg) => { if (!ok) fail.push(msg) }

const browser = await chromium.launch()
const page = await browser.newPage()
page.on("pageerror", (e) => fail.push("erro de JS: " + e.message))
await page.setContent(html)
await page.addScriptTag({ content: stimulus })
await page.addScriptTag({ content: ctrl("ss_dirty_controller.js", "Dirty") + ctrl("ss_dialog_controller.js", "Dialog") })
await page.evaluate(() => {
  // Máscara por JS ao conectar (antes do snapshot do ss-dirty): não pode deixar o form sujo.
  class Mask extends Stimulus.Controller { connect() { this.element.querySelectorAll("[data-mask-on-connect]").forEach((i) => { i.value = "R$ 0,00" }) } }
  window.asked = []
  window.answer = true
  document.getElementById("box").ssConfirm = (msg, opts) => { window.asked.push({ msg, ...opts }); return Promise.resolve(window.answer) }
  const app = Stimulus.Application.start()
  app.register("ss-validate-fake", Mask)
  app.register("ss-dirty", window.Dirty)
  app.register("ss-dialog", window.Dialog)
})
await page.waitForTimeout(100)

const st = (id) => page.evaluate((id) => ({ open: document.getElementById(id).open, asked: window.asked.length, last: window.asked.at(-1) }), id)
const openD = async (id) => { await page.evaluate((id) => document.getElementById(id).ssDialog.open(), id); await page.waitForTimeout(50) }
const settle = () => page.waitForTimeout(400)
const reset = () => page.evaluate(() => { window.asked = []; window.answer = true })

// 1. limpo (com a máscara posta por JS): Esc, X e fundo fecham sem perguntar
for (const how of ["esc", "x", "fundo"]) {
  await reset(); await openD("d1")
  if (how === "esc") await page.keyboard.press("Escape")
  if (how === "x") await page.click("#d1-x")
  if (how === "fundo") await page.mouse.click(5, 5)
  await settle()
  const s = await st("d1")
  check(!s.open && s.asked === 0, `limpo, ${how}: fecha sem perguntar (${JSON.stringify(s)})`)
}

// 2. mexer e voltar ao valor original: não pergunta
await reset(); await openD("d1")
await page.fill("#f1 [name=nome]", "Outra"); await page.fill("#f1 [name=nome]", "Carteira")
await page.keyboard.press("Escape"); await settle()
check(!(await st("d1")).open && (await st("d1")).asked === 0, "voltar ao original: fecha sem perguntar")

// 3. sujo: Esc, X, fundo, outro dismiss e ssDialog.close() perguntam; recusar mantém aberto e os dados
for (const how of ["esc", "x", "fundo", "dismiss", "js"]) {
  await reset(); await openD("d1")
  await page.fill("#f1 [name=banco]", "Nubank")
  await page.evaluate(() => { window.answer = false })
  if (how === "esc") await page.keyboard.press("Escape")
  if (how === "x") await page.click("#d1-x")
  if (how === "fundo") await page.mouse.click(5, 5)
  if (how === "dismiss") await page.click("#f1-other")
  if (how === "js") await page.evaluate(() => document.getElementById("d1").ssDialog.close())
  await settle()
  let s = await st("d1")
  check(s.open && s.asked === 1, `sujo, ${how}, recusar: pergunta e fica aberto (${JSON.stringify(s)})`)
  check(s.last?.title === undefined || s.last?.tone === "warn", `sujo, ${how}: tom warn`)
  check(await page.inputValue("#f1 [name=banco]") === "Nubank", `sujo, ${how}, recusar: mantém o que foi digitado`)
  // confirmar fecha e descarta
  await page.evaluate(() => { window.answer = true })
  await page.evaluate(() => document.getElementById("d1").ssDialog.close()); await settle()
  s = await st("d1")
  check(!s.open && s.asked === 2, `sujo, ${how}, confirmar: fecha (${JSON.stringify(s)})`)
  check(await page.inputValue("#f1 [name=banco]") === "", `sujo, ${how}, confirmar: descarta`)
}

// 4. Esc duas vezes seguidas sem interação (o cancel do Chrome deixa de ser cancelável): pergunta, não fecha sujo
await reset(); await openD("d1")
await page.fill("#f1 [name=banco]", "Inter")
await page.evaluate(() => { window.answer = false })
await page.keyboard.press("Escape"); await settle(); await page.keyboard.press("Escape"); await settle()
check((await st("d1")).open, "Esc duas vezes com o form sujo: não fecha sem perguntar")
await page.evaluate(() => { window.answer = true; document.getElementById("d1").ssDialog.close() }); await settle()

// 5. valor posto por JS sem evento (leitura de comprovante) conta como alteração
await reset(); await openD("d1")
await page.evaluate(() => { document.querySelector("#f1 [name=banco]").value = "Lido do comprovante" })
await page.click("#d1-x"); await settle()
check((await st("d1")).asked === 1, "valor posto por JS sem evento: pergunta")
await settle()

// 6. Cancelar marcado descarta sem perguntar
await reset(); await openD("d1")
await page.fill("#f1 [name=banco]", "Itaú")
await page.click("#f1-cancel"); await settle()
check(!(await st("d1")).open && (await st("d1")).asked === 0, "Cancelar: fecha sem perguntar")

// 7. 422 (start): nasce sujo, pergunta sem mexer
await reset(); await openD("d2")
check(await page.evaluate(() => document.getElementById("f2").ssDirty.dirty()), "422: nasce sujo")
await page.click("#d2-x"); await settle()
check((await st("d2")).asked === 1, "422: fechar pergunta")
await settle()

// 7b. Esc com o foco fora do <dialog> (no body), form sujo: pergunta também
await reset(); await openD("d1")
await page.fill("#f1 [name=banco]", "BB")
await page.evaluate(() => { document.activeElement?.blur(); document.body.focus() })
await page.evaluate(() => { window.answer = false })
await page.keyboard.press("Escape"); await settle(); await page.keyboard.press("Escape"); await settle()
check((await st("d1")).open && (await st("d1")).asked >= 1, `Esc com o foco no body, sujo: pergunta e não fecha (${JSON.stringify(await st("d1"))})`)
await page.evaluate(() => { window.answer = true; document.getElementById("d1").ssDialog.close() }); await settle()

// 8. página: turbo:before-visit pergunta só com alteração, Cancelar e enviar liberam; fechar o modal não deixa aviso
const visit = () => page.evaluate(() => {
  let n = 0; const old = window.confirm; window.confirm = () => { n++; return false }
  const e = new Event("turbo:before-visit", { cancelable: true }); document.dispatchEvent(e)
  window.confirm = old; return { asked: n, blocked: e.defaultPrevented }
})
let v = await visit()
check(v.asked === 0 && !v.blocked, `página limpa: sai sem perguntar (${JSON.stringify(v)})`)
await page.fill("#p1 [name=banco]", "Caixa")
v = await visit()
check(v.asked === 1 && v.blocked, `página suja: pergunta (${JSON.stringify(v)})`)
await page.evaluate(() => document.getElementById("p1-cancel").dispatchEvent(new MouseEvent("click", { bubbles: true })))
v = await visit()
check(v.asked === 0 && !v.blocked, `página, Cancelar: sai sem perguntar (${JSON.stringify(v)})`)
await page.fill("#p1 [name=nome]", "Outra")
await page.evaluate(() => document.getElementById("p1").dispatchEvent(new Event("submit", { bubbles: true, cancelable: false })))
v = await visit()
check(v.asked === 0 && !v.blocked, `página, enviar: sai sem perguntar (${JSON.stringify(v)})`)
const unload = await page.evaluate(() => { const e = new Event("beforeunload", { cancelable: true }); window.dispatchEvent(e); return e.defaultPrevented })
check(!unload, "depois de enviar, beforeunload não segura")
// envio que deu certo com o form ficando na página (edição inline): a próxima alteração volta a avisar
await page.evaluate(() => document.getElementById("p1").dispatchEvent(new CustomEvent("turbo:submit-end", { bubbles: true, detail: { success: true } })))
v = await visit()
check(v.asked === 0 && !v.blocked, `salvo e o form ficou: sem alteração nova, sai sem perguntar (${JSON.stringify(v)})`)
await page.fill("#p1 [name=banco]", "Sicoob")
v = await visit()
check(v.asked === 1 && v.blocked, `salvo e o form ficou: alteração nova pergunta (${JSON.stringify(v)})`)
// form do modal removido (frame limpo): o listener sai junto
await page.evaluate(() => { document.querySelector("#f1 [name=banco]").value = "x"; document.getElementById("f1").remove(); document.getElementById("p1").remove() })
await page.waitForTimeout(50)
v = await visit()
check(v.asked === 0 && !v.blocked, `form removido: nenhum aviso preso (${JSON.stringify(v)})`)

await browser.close()
if (fail.length) { console.error(fail.join("\n")); process.exit(1) }
console.log("ss-dirty + ss-dialog: ok")
