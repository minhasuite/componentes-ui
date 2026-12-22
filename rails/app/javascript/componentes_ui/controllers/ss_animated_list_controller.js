import { Controller } from "@hotwired/stimulus"
import { grow, motionOff, shrink } from "componentes_ui/controllers/ss_collapse"

// v1.93.0 · lista que anima o item que entra ou sai por Turbo Stream (Ss::AnimatedListComponent; par do
// SsAnimatedItem). Vai no contêiner da lista (<ul>, <ol>, <div>, <tbody>): data-controller="ss-animated-list".
//
//   append / prepend / before / after  com o alvo no contêiner (ou dentro dele): o item novo entra abrindo espaço
//                                      (altura, margem, padding, opacidade e escala .94 → 1, --ss-dur-medium e
//                                      --ss-ease-enter) e as linhas de baixo descem;
//   remove                             com o alvo dentro do contêiner: o item sai encolhendo (--ss-ease-exit), fica
//                                      inert e aria-hidden enquanto isso, e só então sai do DOM; as de baixo sobem;
//   replace / update                   passam direto, sem animar (o que já estava na página também não anima).
//
// O turbo:before-stream-render nasce no <turbo-stream>, que não fica dentro da lista: o ouvinte é um só, no
// document, e só age quando o alvo do stream (target/targets) é um contêiner marcado ou está dentro dele; os outros
// streams da página passam sem atraso. Item que já está encolhido pelo ss-undoable (.is-removing, o remove que volta
// do servidor depois do commit) sai na hora, sem animar de novo. Linha de tabela (<tr>): encolhe o conteúdo das
// células (ver ss_collapse.js).
//
// Foco e leitor de tela: se o foco estava no item que sai, ele vai para o vizinho (o próximo item; no fim, o
// anterior), não para o <body>. O que entra não pega o foco nem cria região viva (o anúncio é do aviso do produto).
// Reduzir movimento (o do sistema ou .ss-reduce-motion no <html>): entra e sai na hora.
const lists = new Set()
const ENTERING = "data-ss-entering"
const FOCUSABLE = "a[href], button:not([disabled]), input:not([disabled]):not([type=hidden]), select:not([disabled]), textarea:not([disabled]), summary, [tabindex]:not([tabindex='-1'])"

// Os elementos que o stream vai atingir (o Turbo 8 tem targetElements; sem ele, lê target/targets).
function targetsOf(stream) {
  if (Array.isArray(stream.targetElements)) return stream.targetElements
  const id = stream.getAttribute("target")
  if (id) return [document.getElementById(id)].filter(Boolean)
  const sel = stream.getAttribute("targets")
  return sel ? [...document.querySelectorAll(sel)] : []
}

// O contêiner marcado em que o alvo está: `inside` exige que seja um item de dentro (remove, before, after);
// sem ele, vale o próprio contêiner (append, prepend).
function listFor(target, inside) {
  for (const l of lists) {
    if (target === l.element ? !inside : l.element.contains(target)) return l
  }
  return null
}

function onStream(event) {
  const stream = event.target
  const action = stream.getAttribute?.("action")
  if (!["append", "prepend", "before", "after", "remove"].includes(action) || lists.size === 0) return
  const inside = action !== "append" && action !== "prepend"
  const hits = targetsOf(stream).filter((t) => listFor(t, inside))
  if (hits.length === 0) return
  const render = event.detail.render
  if (action === "remove") event.detail.render = async (s) => { await Promise.all(hits.map(leave)); await render(s) }
  else event.detail.render = async (s) => { mark(s); await render(s); enter() }
}

// Marca os itens do <template> do stream: depois do render, os novos na página são os que têm a marca. Item com id
// que já estava na página (o Turbo tira o repetido e põe de novo) não conta como novo.
function mark(stream) {
  const tpl = stream.querySelector(":scope > template")
  for (const el of tpl?.content.children || []) {
    if (!(el.id && document.getElementById(el.id))) el.setAttribute(ENTERING, "")
  }
}

function enter() {
  for (const el of document.querySelectorAll(`[${ENTERING}]`)) {
    el.removeAttribute(ENTERING)
    if (listFor(el, true)) grow(el)
  }
}

// O último elemento com foco: o Turbo desliga o botão que enviou o form durante o envio, e o foco cai no <body>
// antes de o remove chegar. Sem isso, o foco do botão Excluir se perderia.
let lastFocus = null
const onFocusIn = (e) => { lastFocus = e.target }

// O foco está no item que sai (ou estava, e caiu no <body>): passa para o vizinho (o primeiro focável do próximo
// item; no fim, do anterior).
function passFocus(el) {
  const active = document.activeElement
  const lost = (!active || active === document.body) && lastFocus && el.contains(lastFocus)
  if (!el.contains(active) && !lost) return
  const usable = (n) => n && !n.inert && !n.hidden && !n.classList.contains("is-removing") && !n.hasAttribute("aria-hidden")
  const pick = (n) => n.matches(FOCUSABLE) ? n : n.querySelector(FOCUSABLE)
  for (const dir of ["nextElementSibling", "previousElementSibling"]) {
    for (let n = el[dir]; n; n = n[dir]) {
      if (!usable(n)) continue
      const f = pick(n)
      if (f) { f.focus({ preventScroll: true }); return }
    }
  }
  const box = listFor(el, true)?.element
  if (box) {
    if (!box.matches(FOCUSABLE)) box.tabIndex = -1
    box.focus({ preventScroll: true })
  }
}

function leave(el) {
  if (el.classList.contains("is-removing") || el.hidden) return null // o ss-undoable já encolheu: sai na hora
  passFocus(el)
  el.inert = true
  el.setAttribute("aria-hidden", "true")
  el.classList.add("is-removing")
  return shrink(el)?.finished.catch(() => {}) ?? null
}

export default class extends Controller {
  connect() {
    if (lists.size === 0) {
      document.addEventListener("turbo:before-stream-render", onStream)
      document.addEventListener("focusin", onFocusIn)
    }
    lists.add(this)
  }

  disconnect() {
    lists.delete(this)
    if (lists.size === 0) {
      document.removeEventListener("turbo:before-stream-render", onStream)
      document.removeEventListener("focusin", onFocusIn)
      lastFocus = null
    }
  }

  // Por script (sem Turbo Stream): tira o item encolhendo, como o remove, e devolve a promessa do fim.
  async remove(el) {
    if (!el?.isConnected) return
    await leave(el)
    el.remove()
  }

  // Por script: anima a entrada de um item que o produto acabou de pôr na lista.
  insert(el) {
    if (el?.isConnected && !motionOff()) grow(el)
  }
}
