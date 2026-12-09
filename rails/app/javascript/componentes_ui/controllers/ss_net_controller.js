import { Controller } from "@hotwired/stimulus"

// v1.40.0: erro de rede numa requisição do Turbo (envio de form, visita, frame) não fica mais mudo. O ouvinte de
// turbo:fetch-request-error no documento é ligado aqui mesmo, ao carregar o arquivo (o eagerLoadControllersFrom
// da gem já importa), sem passo no produto, como o autoAttach do ss_in_view:
// - mostra um aviso só (sem empilhar) na pilha #ss-toasts, do modelo <template data-ss-net-toast> que o
//   Ss::ToastStackComponent põe (textos do i18n da gem); sem o modelo, monta o mesmo aviso com os textos de reserva;
// - "Tentar de novo" reenvia o mesmo form pelo mesmo botão, recarrega o frame ou refaz a visita, só no clique
//   (nunca sozinho, para não duplicar um POST que chegou ao servidor); o × só fecha;
// - some na próxima resposta que der certo (turbo:before-fetch-response com 2xx/3xx);
// - ignora o evento já tratado no lugar (ss_logbook, ss_roster e quem mais marcar event.ssNetHandled = true ou
//   cancelar o evento) e a busca antecipada do Turbo (prefetch ao passar o mouse);
// - o botão que enviou volta ao normal: o Turbo devolve o texto do data-turbo-submits-with e o disabled; aqui sai o
//   form[aria-busy] e o ss-busy se desfaz sozinho (ss_busy_controller.js).
const FALLBACK = {
  pt: {
    offline: "Sem conexão. Confira a internet.",
    retry: "Tentar de novo",
    close: "Fechar aviso"
  },
  en: {
    offline: "No connection. Check your internet.",
    retry: "Try again",
    close: "Close notice"
  },
  es: {
    offline: "Sin conexión. Revisa tu internet.",
    retry: "Intentar de nuevo",
    close: "Cerrar aviso"
  }
}

const submitters = new WeakMap() // form → botão que enviou (o turbo:submit-start diz qual)
let last = null // { target, url, method, submitter } da requisição que falhou

const isPrefetch = (request) => {
  const h = request?.fetchOptions?.headers || request?.headers || {}
  const v = typeof h.get === "function" ? h.get("X-Sec-Purpose") : h["X-Sec-Purpose"]
  return v === "prefetch"
}

function texts() {
  const lang = (document.documentElement.lang || "pt").slice(0, 2).toLowerCase()
  return FALLBACK[lang] || FALLBACK.pt
}

function current() { return document.querySelector(".ss-toast[data-ss-net]") }

function build() {
  const tpl = document.querySelector("template[data-ss-net-toast]")
  if (tpl) return tpl.content.firstElementChild.cloneNode(true)
  const t = texts()
  const el = document.createElement("div")
  el.className = "ss-toast is-bad is-paused"
  el.setAttribute("role", "alert")
  el.dataset.ssNet = ""
  el.dataset.controller = "ss-toast"
  el.dataset.ssToastStickyValue = "true"
  el.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="10" fill="currentColor" opacity=".18"/>' +
    '<path d="M12 7v6m0 3.5v.01" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"/></svg>' +
    '<span class="ss-toast-msg"></span><button type="button" class="ss-toast-action" data-ss-net-retry></button>' +
    '<button type="button" class="ss-toast-close" data-action="ss-toast#close">×</button>'
  el.querySelector(".ss-toast-msg").textContent = t.offline
  el.querySelector("[data-ss-net-retry]").textContent = t.retry
  el.querySelector(".ss-toast-close").setAttribute("aria-label", t.close)
  return el
}

function stack() {
  let s = document.getElementById("ss-toasts")
  if (!s) {
    s = document.createElement("div")
    s.id = "ss-toasts"
    s.className = "ss-toasts"
    s.dataset.position = "bottom-right"
    s.setAttribute("aria-live", "polite")
    document.body.appendChild(s)
  }
  return s
}

function show() {
  if (current()) return
  stack().appendChild(build())
}

function hide() {
  const t = current()
  if (!t) return
  const close = t.querySelector(".ss-toast-close")
  if (close && t.dataset.controller?.includes("ss-toast")) close.click()
  // Sem o Stimulus do ss-toast (ou ele não fechou): tira direto.
  setTimeout(() => t.remove(), 450)
}

function onError(event) {
  if (event.ssNetHandled || event.defaultPrevented) return
  const request = event.detail?.request
  if (isPrefetch(request)) return
  const target = event.target
  const form = target instanceof HTMLFormElement ? target : null
  form?.removeAttribute("aria-busy")
  last = {
    target,
    url: request?.url?.href || request?.url?.toString?.() || null,
    method: String(request?.method || "get").toLowerCase(),
    submitter: (form && (request?.delegate?.submitter || submitters.get(form))) || null
  }
  show()
}

function retry() {
  const ctx = last
  hide()
  last = null
  if (!ctx) return window.location.reload()
  const { target, url, method, submitter } = ctx
  if (target instanceof HTMLFormElement && target.isConnected) {
    const by = submitter?.isConnected && submitter.form === target ? submitter : undefined
    if (by) by.disabled = false
    return target.requestSubmit(by)
  }
  if (target?.tagName === "TURBO-FRAME" && target.isConnected) {
    return target.src ? target.reload() : window.location.reload()
  }
  if (url && method === "get") return window.Turbo?.visit ? window.Turbo.visit(url) : window.location.assign(url)
  window.location.reload()
}

if (!window.ssNetAttached) {
  window.ssNetAttached = true
  document.addEventListener("turbo:submit-start", (e) => {
    const s = e.detail?.formSubmission
    if (s?.formElement) submitters.set(s.formElement, s.submitter || null)
  })
  document.addEventListener("turbo:fetch-request-error", onError)
  document.addEventListener("turbo:before-fetch-response", (e) => {
    const r = e.detail?.fetchResponse
    if (r && (r.succeeded ?? r.response?.ok)) hide()
  })
  document.addEventListener("click", (e) => {
    const b = e.target.closest?.("[data-ss-net-retry]")
    if (!b) return
    e.preventDefault()
    retry()
  })
}

// Sem comportamento por elemento: o arquivo existe para o ouvinte global acima. data-controller="ss-net" não é
// preciso em lugar nenhum.
export default class extends Controller {}
