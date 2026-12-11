// v1.52.0: o ss-validate num navegador de verdade (Chromium do Playwright), no erro do servidor (o 422 que
// re-renderiza o form com .ss-field.is-invalid / aria-invalid): foco no 1º campo errado, só se nada tem o foco e só
// no 1º form com erro da página; abre o <details> em volta; os campos marcados contam como tocados (a mensagem some
// ao corrigir); sem erro o foco não muda. O Stimulus não entra: um Controller mínimo dá element e os values.
// Roda onde há o pacote playwright (o v1_52_0_web_test.rb chama quando acha; à mão, no container da suíte):
//   podman run --rm -v "$PWD:/w:z" mcr.microsoft.com/playwright:v1.56.1-noble bash -c 'mkdir /tmp/x && cd /tmp/x &&
//     npm i -s --no-save playwright@1.56.1 >/dev/null && ln -s /tmp/x/node_modules /node_modules && cd /w && node rails/sample/test/js/ss_validate_check.mjs'
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { dirname, join } from "node:path"
import { chromium } from "playwright"

const here = dirname(fileURLToPath(import.meta.url))
const src = readFileSync(join(here, "../../../app/javascript/componentes_ui/controllers/ss_validate_controller.js"), "utf8")
  .replace(/^import .*$/m, "")
  .replace("export default class extends Controller", "window.Validate = class extends Controller")

const shim = `
class Controller {
  constructor(el) {
    this.element = el
    for (const k of Object.keys(this.constructor.values || {}))
      Object.defineProperty(this, k + "Value", { get: () => el.getAttribute("data-ss-validate-" + k + "-value") || "" })
  }
}
window.ligar = (ids) => ids.forEach((id) => { const c = new Validate(document.getElementById(id)); c.connect() })`

const campo = (id, { erro = false, valor = "" } = {}) =>
  `<div class="ss-field${erro ? " is-invalid" : ""}"><label for="${id}">${id}</label>` +
  `<input class="ss-input" id="${id}" name="${id}" value="${valor}" required${erro ? ' aria-invalid="true"' : ""}>` +
  (erro ? `<small class="ss-field-error" id="${id}_error">Não pode ficar em branco</small>` : "") + `</div>`

const browser = await chromium.launch()
const page = await browser.newPage()
let casos = 0
let erros = 0
const ativo = () => page.evaluate(() => document.activeElement?.id || document.activeElement?.tagName)
const caso = async (nome, esperado, obtido) => {
  casos++
  if (esperado !== obtido) { erros++; console.log(`FALHOU ${nome}: esperado ${esperado}, veio ${obtido}`) }
}
const montar = async (corpo, ligar) => {
  await page.setContent(`<!doctype html><body>${corpo}<script>${shim}\n${src}</script></body>`)
  await page.evaluate((ids) => window.ligar(ids), ligar)
}

// 1. Erro do servidor: foco no 1º campo errado (não no 1º campo do form).
await montar(`<form id="f1">${campo("a1", { valor: "ok" })}${campo("a2", { erro: true })}${campo("a3", { erro: true })}</form>`, ["f1"])
await caso("foco no 1º errado", "a2", await ativo())

// 2. Dois forms com erro: o 1º da página leva o foco, mesmo se o 2º conecta antes.
await montar(`<form id="f1">${campo("b1", { erro: true })}</form><form id="f2">${campo("c1", { erro: true })}</form>`, ["f2", "f1"])
await caso("1º form com erro, 2º não rouba", "b1", await ativo())

// 3. Algo já tem o foco (busca, frame carregado depois): não rouba.
await montar(`<input id="busca"><form id="f1">${campo("d1", { erro: true })}</form>`, [])
await page.focus("#busca")
await page.evaluate(() => window.ligar(["f1"]))
await caso("não rouba o foco", "busca", await ativo())

// 4. Sem erro: o foco não muda (autofocus continua valendo) e nada é marcado.
await montar(`<form id="f1">${campo("e1")}<input id="e2" autofocus></form>`, [])
await page.focus("#e2")
await page.evaluate(() => window.ligar(["f1"]))
await caso("sem erro, foco fica", "e2", await ativo())
await montar(`<form id="f1">${campo("e3")}</form>`, ["f1"])
await caso("sem erro e sem foco, segue no body", "BODY", await ativo())

// 5. Campo errado dentro de <details> fechado (item em linha da lista): abre e foca.
await montar(`<details id="item"><summary>Loja</summary><form id="f1">${campo("g1", { erro: true })}</form></details>`, ["f1"])
await caso("details aberto", true, await page.evaluate(() => document.getElementById("item").open))
await caso("foco dentro do details", "g1", await ativo())

// 6. Marcado pelo servidor conta como tocado: corrigir tira o erro enquanto digita.
await montar(`<form id="f1" data-ss-validate-required-value="Preencha este campo.">${campo("h1", { erro: true })}</form>`, ["f1"])
await page.type("#h1", "Matriz")
await caso("erro some ao corrigir", false, await page.evaluate(() => document.querySelector("#h1").closest(".ss-field").classList.contains("is-invalid")))
await caso("aria-invalid sai", null, await page.evaluate(() => document.querySelector("#h1").getAttribute("aria-invalid")))

// 6b. Campo fora do <form>, ligado por form= (a linha da lista de lojas): conta e leva o foco.
await montar(`<form id="f1"></form><div>${campo("n1", { valor: "ok" }).replace("<input ", '<input form="f1" ')}${campo("n2", { erro: true }).replace("<input ", '<input form="f1" ')}</div>`, ["f1"])
await caso("form= leva o foco", "n2", await ativo())

// 7. Input sintético (a máscara formatando ao conectar) não apaga o erro do servidor.
await montar(`<form id="f1">${campo("m1", { erro: true, valor: "12345" })}</form>`, ["f1"])
await page.evaluate(() => { const i = document.getElementById("m1"); i.value = "123.45"; i.dispatchEvent(new Event("input", { bubbles: true })) })
await caso("sintético mantém o erro", true, await page.evaluate(() => document.querySelector("#m1").closest(".ss-field").classList.contains("is-invalid")))

// 8. Rola de novo depois do scroll ao topo (o Turbo depois de renderizar a resposta do form).
await page.setViewportSize({ width: 800, height: 400 })
await montar(`<div style="height:2000px"></div><form id="f1">${campo("r1", { erro: true })}</form><div style="height:2000px"></div>`, [])
await page.evaluate(() => { window.ligar(["f1"]); window.scrollTo(0, 0) })
await page.waitForTimeout(100)
await caso("rolou até o campo depois do topo", true, await page.evaluate(() => window.scrollY > 1000))

await browser.close()
console.log(`${casos} casos, ${erros} erros`)
process.exit(erros ? 1 : 0)
