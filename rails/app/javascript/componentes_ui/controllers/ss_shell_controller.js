import { Controller } from "@hotwired/stimulus"

// Moldura do Ss::AppShellComponent: recolhe o menu (desktop, lembrado), abre a
// gaveta (celular), fecha com Esc/fundo e abre a busca (.ss-command) com Ctrl+K.
// Os textos de recolher/expandir vêm do componente (I18n), não daqui.
// searchAction: id do <dialog> que a busca abre (sem ele, o 1º dialog.ss-command).
// v1.73.0: "/" (slash) vai para a busca da tela ([data-ss-search]) ou, sem ela, abre a mesma paleta.
// v1.107.0: com a busca da tela numa caixa recolhível fechada (Ss::FilterInputComponent(collapsible: true)), o "/" a
// abre pela lupa (o open do ss-search-toggle, que alarga a caixa e põe o foco no campo).
// v1.75.1: o Ctrl+K ignora keydown sem tecla (escolha no <datalist> do Chrome); o preventDefault é dentro do search.
//
// v0.10.1: o recolhido fica também no <html> (data-ss-shell-collapsed), que o Turbo não troca
// (nem no morph), e num cookie (ss_shell_collapsed=1/0) que o servidor lê para já desenhar
// recolhido. O ss_app_shell_head (inline no <head>) põe o atributo antes da 1ª pintura.
const KEY = "ss-shell-collapsed"
const COOKIE = "ss_shell_collapsed"
const HTML_ATTR = "data-ss-shell-collapsed"

// Escolha guardada: "1", "0" ou null (nunca escolheu).
function saved() {
  let v = null
  try { v = localStorage.getItem(KEY) } catch (_) {}
  if (v === "1" || v === "0") return v
  const m = document.cookie.match(/(?:^|;\s*)ss_shell_collapsed=([01])/)
  return m ? m[1] : null
}

function save(on) {
  const v = on ? "1" : "0"
  try { localStorage.setItem(KEY, v) } catch (_) {}
  document.cookie = `${COOKIE}=${v}; path=/; max-age=31536000; samesite=lax`
}

const OWN_SHORTCUT = '[data-controller~="ss-command"][data-ss-command-shortcut-value]:not([data-ss-command-shortcut-value=""])'

// v1.73.0: foco num campo de texto (a tecla é do texto, não atalho).
const typing = (t) => !!(t?.isContentEditable || t?.closest?.("input, textarea, select, [contenteditable=''], [contenteditable='true']"))

// v1.73.0: [data-ss-single-keys="off"] em qualquer lugar da página desliga as teclas soltas ("/", N, C, "g p").
const singleKeysOff = () => !!document.querySelector('[data-ss-single-keys="off"]')

// v1.73.0: a busca da tela. [data-ss-search] no campo (ou num elemento em volta dele); fora de <dialog> e habilitado.
function searchField() {
  for (const el of document.querySelectorAll("[data-ss-search]")) {
    const field = el.matches("input, textarea") ? el : el.querySelector("input, textarea")
    if (field && !field.disabled && !field.closest("dialog")) return field
  }
  return null
}

// Texto para comparar na busca: sem acento e em minúsculas.
const fold = (v) => (v || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().trim()

export default class extends Controller {
  static targets = ["side", "collapse", "burger", "tenantSearch", "tenantEmpty"]
  static values = {
    searchAction: String,
    collapseLabel: { type: String, default: "Recolher menu" },
    expandLabel: { type: String, default: "Expandir menu" }
  }

  connect() {
    this.sync()
    this.closeOnVisit = () => this.close()
    // Depois de um morph o elemento é o mesmo (sem connect), mas os atributos voltam aos do servidor.
    this.onRender = () => this.sync()
    document.addEventListener("turbo:visit", this.closeOnVisit)
    document.addEventListener("turbo:morph", this.onRender)
    document.addEventListener("turbo:render", this.onRender)
  }

  disconnect() {
    document.removeEventListener("turbo:visit", this.closeOnVisit)
    document.removeEventListener("turbo:morph", this.onRender)
    document.removeEventListener("turbo:render", this.onRender)
  }

  // Escolha do usuário (vale para toda moldura da página, pelo <html>); sem ela, o
  // collapsed: do servidor (data-collapsed no elemento), sem mexer no <html>.
  sync() {
    const v = saved()
    if (v) this.setCollapsed(v === "1")
    else this.setCollapsed(this.element.hasAttribute("data-collapsed"), false)
  }

  get mobile() { return matchMedia("(max-width: 1023px)").matches }

  toggle() {
    if (this.mobile) return this.close()
    const on = !this.element.hasAttribute("data-collapsed")
    this.setCollapsed(on)
    save(on)
  }

  setCollapsed(on, global = true) {
    this.element.toggleAttribute("data-collapsed", on)
    if (global) document.documentElement.toggleAttribute(HTML_ATTR, on)
    if (this.hasCollapseTarget) {
      this.collapseTarget.setAttribute("aria-expanded", on ? "false" : "true")
      const label = on ? this.expandLabelValue : this.collapseLabelValue
      this.collapseTarget.setAttribute("aria-label", label); this.collapseTarget.title = label
    }
  }

  open() {
    this.element.setAttribute("data-open", "")
    if (this.hasBurgerTarget) this.burgerTarget.setAttribute("aria-expanded", "true")
    this.sideTarget.querySelector("a, summary, button")?.focus()
  }

  close() {
    if (!this.element.hasAttribute("data-open")) return
    this.element.removeAttribute("data-open")
    if (this.hasBurgerTarget) { this.burgerTarget.setAttribute("aria-expanded", "false"); this.burgerTarget.focus() }
  }

  // v1.15.0: busca no menu de troca de empresa (nome e detalhe, sem acento; dígitos do CNPJ também).
  filterTenants() {
    const q = fold(this.tenantSearchTarget.value)
    // Só dígitos e pontuação (CNPJ digitado com ou sem pontos): compara os dígitos.
    const digits = /^[\d.\/\s-]+$/.test(q) ? q.replace(/\D/g, "") : ""
    const items = [...this.tenantSearchTarget.parentElement.querySelectorAll(":scope > .ss-shell-tenant-item")]
    let shown = 0
    items.forEach((item) => {
      const text = fold(item.title || item.textContent)
      const hit = !q || text.includes(q) || (digits.length >= 2 && text.replace(/\D/g, "").includes(digits))
      item.hidden = !hit
      if (hit) shown++
    })
    if (this.hasTenantEmptyTarget) this.tenantEmptyTarget.hidden = shown > 0
  }

  // Abriu o menu de troca: foco na busca (se houver). Fechou: limpa o filtro.
  tenantToggle(event) {
    const details = event.currentTarget
    if (!this.hasTenantSearchTarget) return
    if (details.open) { this.tenantSearchTarget.focus() } else { this.tenantSearchTarget.value = ""; this.filterTenants() }
  }

  closeTenants(event) {
    const details = event.currentTarget
    if (!details.open) return
    event.stopPropagation()
    details.open = false
    details.querySelector("summary")?.focus()
  }

  search(event) {
    const key = event?.type === "keydown"
    if (key) {
      // v1.75.1: keydown que não é tecla de verdade sai calado. Ao escolher uma sugestão de <datalist>, o Chrome dispara
      // um keydown sem key (não é KeyboardEvent); o filtro ctrl+k/meta+k do Stimulus só vale para KeyboardEvent, então
      // esse evento chegava aqui pelas duas ações e abria a busca duas vezes. Sem preventDefault: o valor vai pro campo.
      if (!(event instanceof KeyboardEvent) || !event.key) return
      // v1.75.1: o preventDefault saiu da ação (era :prevent, que cancelava também o keydown falso) e fica aqui, só no
      // Ctrl/Cmd+K de verdade (inclusive com paleta de atalho próprio), senão o navegador abre a busca dele.
      event.preventDefault()
    }
    // Ctrl+K com uma paleta ss-command de atalho na página: ela mesma abre (não abre duas vezes).
    if (key && document.querySelector(OWN_SHORTCUT)) return
    // v1.73.0: Ctrl+K de novo com a paleta da moldura aberta fecha (como a paleta de atalho próprio).
    const open = key && this.searchDialog
    if (open?.open) { open.close(); return }
    this.openSearch()
  }

  // v1.73.0: "/" fora de campo vai para a busca da tela ([data-ss-search]: abre o <details> recolhido em volta, foco e
  // seleciona o texto); sem busca na tela, abre a mesma paleta do Ctrl+K. Nada com Ctrl/Alt/⌘, com o foco num campo de
  // texto, com um <dialog> aberto, com o evento já tratado ou com as teclas soltas desligadas ([data-ss-single-keys=off]).
  slash(event) {
    if (event.key !== "/" || event.ctrlKey || event.metaKey || event.altKey || event.defaultPrevented) return
    if (typing(event.target) || document.querySelector("dialog[open]") || singleKeysOff()) return
    const field = searchField()
    if (field) {
      event.preventDefault()
      for (let d = field.closest("details"); d; d = d.parentElement?.closest("details")) d.open = true
      const lupa = field.closest('.is-collapsible[data-state="closed"]')?.querySelector(".ss-search-lupa")
      if (lupa) lupa.click()
      field.focus()
      field.select?.()
      return
    }
    if (this.searchDialog) { event.preventDefault(); this.openSearch() }
  }

  // A paleta que a busca abre: a do search_action ou o 1º dialog.ss-command.
  get searchDialog() {
    return this.searchActionValue ? document.getElementById(this.searchActionValue) : document.querySelector("dialog.ss-command")
  }

  openSearch() {
    // O app pode tratar a busca do jeito dele (preventDefault no "ss-shell:search").
    const ev = this.dispatch("search", { cancelable: true, detail: { action: this.searchActionValue } })
    if (ev.defaultPrevented) return
    const dialog = this.searchDialog
    if (!dialog) return
    this.close()
    if (dialog.matches('[data-controller~="ss-command"]')) return dialog.dispatchEvent(new CustomEvent("ss-command:open"))
    if (dialog.open) return
    dialog.showModal()
    dialog.querySelector("input")?.focus()
  }
}
