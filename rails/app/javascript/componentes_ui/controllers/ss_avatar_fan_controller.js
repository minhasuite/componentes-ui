import { Controller } from "@hotwired/stimulus"

// .ss-avatars--fan (v1.90.0, par do SsAvatarStack(fan: true)): o toque e o teclado da pilha que abre em leque. O
// hover (só @media (hover: hover)) e o foco (:focus-within) abrem pelo CSS; aqui fica o que o CSS não faz:
//   - toque (pointerType touch/pen) na pilha alterna data-open="true"/"false"; o mouse não alterna no clique, para não
//     abrir pelo hover e fechar na mesma batida. Toque num link ou botão dentro (o "+") segue o próprio caminho e não
//     mexe no leque;
//   - toque fora, Esc e o foco saindo fecham;
//   - aria-expanded acompanha o estado (hover, foco ou data-open).
// O contêiner é a parada de Tab (tabindex="0", role="group", aria-label com os nomes); os avatares não. O listener do
// documento sai no disconnect (Turbo).
//
//   <div class="ss-avatars ss-avatars--fan" data-controller="ss-avatar-fan" tabindex="0" role="group"
//        aria-label="Ana Souza, Bruno Lima e mais 3 pessoas"> <%= ss_avatar(...) %> … </div>
export default class extends Controller {
  connect() {
    this.onOutside = (e) => { if (!this.element.contains(e.target)) this.close() }
    this.onUp = (e) => this.tap(e)
    this.onKey = (e) => { if (e.key === "Escape" && this.isOpen) { this.close(); e.stopPropagation() } }
    this.onFocusOut = (e) => { if (!this.element.contains(e.relatedTarget)) this.reset() }
    this.onLeave = (e) => { if (e.pointerType === "mouse" && this.element.dataset.open === "false") this.reset() }
    this.sync = () => this.update()
    document.addEventListener("pointerdown", this.onOutside, true)
    this.element.addEventListener("pointerup", this.onUp)
    this.element.addEventListener("keydown", this.onKey)
    this.element.addEventListener("focusout", this.onFocusOut)
    this.element.addEventListener("pointerleave", this.onLeave)
    for (const ev of ["pointerenter", "pointerleave", "focusin", "focusout"]) this.element.addEventListener(ev, this.sync)
    this.update()
  }

  disconnect() {
    document.removeEventListener("pointerdown", this.onOutside, true)
    this.element.removeEventListener("pointerup", this.onUp)
    this.element.removeEventListener("keydown", this.onKey)
    this.element.removeEventListener("focusout", this.onFocusOut)
    this.element.removeEventListener("pointerleave", this.onLeave)
    for (const ev of ["pointerenter", "pointerleave", "focusin", "focusout"]) this.element.removeEventListener(ev, this.sync)
    // O cache do Turbo guarda a pilha fechada.
    delete this.element.dataset.open
    this.element.setAttribute("aria-expanded", "false")
  }

  get isOpen() {
    const forced = this.element.dataset.open
    if (forced === "false") return false
    if (forced !== undefined) return true
    const hover = matchMedia("(hover: hover)").matches && this.element.matches(":hover")
    return hover || this.element.matches(":focus-within")
  }

  tap(e) {
    if (e.pointerType === "mouse") return
    if (e.target.closest("a, button") && this.element.contains(e.target.closest("a, button"))) return
    // Decide pelo que o toque pôs, não pelo :focus-within: o próprio toque dá foco ao contêiner (e o abriria antes).
    this.element.dataset.open === "true" ? this.close() : this.open()
  }

  open() {
    this.element.dataset.open = "true"
    this.update()
  }

  close() {
    if (this.element.dataset.open === undefined && !this.isOpen) return
    this.element.dataset.open = "false"
    this.update()
  }

  // Volta ao comando do CSS (hover e foco), sem estado forçado.
  reset() {
    delete this.element.dataset.open
    this.update()
  }

  update() {
    // :hover e :focus-within só valem depois do evento: lê no próximo quadro.
    requestAnimationFrame(() => this.element.setAttribute("aria-expanded", String(this.isOpen)))
  }
}
