import { Controller } from "@hotwired/stimulus"

// Barra de filtros com a busca num turbo-frame (v1.24.0, Ss::FilterBarComponent search_form: { frame: }): a busca troca
// só a lista, então os links da barra (chips, opções do "+ Filtro") e o form dos campos livres ainda têm a busca de
// quando a página veio. Na hora do clique/envio, eles levam o texto atual da busca (e perdem a página).
// O envio da busca que ainda está na fila é cancelado no clique (a página nova já leva o texto).
// "/" (shortcut:) foca a busca quando o foco não está num campo e não há diálogo aberto.
export default class extends Controller {
  static targets = ["search"]

  follow(event) {
    const link = event.target.closest?.("a[href]")
    if (!link || !this.hasSearchTarget) return
    this.#cancelQueued()
    if (link.classList.contains("ss-fb-clear")) return
    const url = new URL(link.getAttribute("href"), window.location.href)
    this.#apply(url.searchParams)
    link.setAttribute("href", url.pathname + (url.search || ""))
  }

  sync(event) {
    const form = event.target
    if (!this.hasSearchTarget || form.contains(this.searchTarget)) return
    this.#cancelQueued()
    const name = this.searchTarget.name
    let input = form.querySelector(`input[type=hidden][name="${CSS.escape(name)}"]`)
    const value = this.searchTarget.value.trim()
    if (!value) { input?.remove(); return }
    if (!input) {
      input = document.createElement("input")
      input.type = "hidden"
      input.name = name
      form.prepend(input)
    }
    input.value = value
  }

  key(event) {
    if (event.key !== "/" || event.ctrlKey || event.metaKey || event.altKey || event.defaultPrevented) return
    if (!this.hasSearchTarget || !this.searchTarget.hasAttribute("aria-keyshortcuts")) return
    const t = event.target
    if (t.isContentEditable || ["INPUT", "TEXTAREA", "SELECT"].includes(t.tagName)) return
    if (document.querySelector("dialog[open]")) return
    event.preventDefault()
    this.searchTarget.focus()
    this.searchTarget.select()
  }

  // Envio da busca ainda na fila (ss-autosubmit, 350 ms): sairia depois do clique e cancelaria a visita da página.
  #cancelQueued() {
    const form = this.searchTarget.form
    const auto = form && this.application.getControllerForElementAndIdentifier(form, "ss-autosubmit")
    if (auto) clearTimeout(auto.timer)
  }

  #apply(params) {
    const value = this.searchTarget.value.trim()
    if (value) params.set(this.searchTarget.name, value)
    else params.delete(this.searchTarget.name)
    params.delete("page")
  }
}
