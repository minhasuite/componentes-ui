import { Controller } from "@hotwired/stimulus"
import { reduced } from "componentes_ui/controllers/ss_motion_controller"

// v1.9 · skeleton que vira conteúdo (par do SsSkeletonSwitch do Flutter). Vai no <turbo-frame> do
// Ss::SkeletonComponent(frame:) (o componente já liga). Quando o frame chega, em vez da troca seca:
// uma cópia do esqueleto fica por cima esmaecendo (.ss-skel-ghost) enquanto o conteúdo novo aparece e
// sobe --ss-dist-medium (.ss-skel-in, --ss-dur-medium com --ss-ease-enter): o crossfade.
// Só anima a troca que sai do esqueleto; navegar dentro do frame depois troca normal. Menos movimento:
// troca direto. Sem frame (Turbo Stream que substitui o .ss-skel), ponha a classe .ss-skel-in no conteúdo.
//
// v1.41 · falha do bloco: resposta de erro (4xx/5xx: turbo:before-fetch-response, antes do Turbo trocar a página
// inteira pela de erro, que traz turbo-visit-control "reload"), resposta sem o frame (turbo:frame-missing) ou erro de
// rede (turbo:fetch-request-error) não troca a página nem mostra "Content missing". O recheio vira uma nota
// curta (.ss-note com .ss-frame-failed) com "Tentar de novo": o botão põe o esqueleto do começo de volta e
// chama frame.reload(). O resto da página continua usável.
//
// v1.95.0 · varredura (par do SsSkeletonSwitch(reveal: SsSkeletonReveal.sweep)): o padrão passa a ser revelar o conteúdo que
// chega com uma máscara em gradiente que anda da esquerda para a direita (da direita em RTL), a classe .ss-skel-reveal
// (--ss-dur-medium, --ss-ease-enter), enquanto a cópia do esqueleto esmaece no mesmo ritmo. data-ss-skeleton-reveal-value
// "fade" (frame: { data: { ss_skeleton_reveal_value: "fade" } }) volta ao crossfade de antes (.ss-skel-in). No fim
// (animationend do próprio filho, ou o setTimeout de segurança) saem a classe, a cópia e o is-ss-revealing: não sobra
// máscara. Menos movimento (sistema ou .ss-reduce-motion no <html>): troca direto, sem classe.
// O esqueleto do frame: um .ss-skel ou o .ss-skel-group (vários esqueletos na grade do bloco, v1.41).
const SKEL = ":scope > :is(.ss-skel, .ss-skel-group)"

export default class extends Controller {
  static values = { failed: { type: String, default: "Não deu para carregar este bloco." },
                    retry: { type: String, default: "Tentar de novo" },
                    reveal: { type: String, default: "sweep" } }

  connect() {
    const skel = this.element.querySelector(SKEL)
    if (skel) this.skeleton = skel.cloneNode(true)
    this.onRender = (e) => this.wrap(e)
    this.onMissing = (e) => this.missing(e)
    this.onResponse = (e) => this.response(e)
    this.onError = () => this.fail()
    this.element.addEventListener("turbo:before-frame-render", this.onRender)
    this.element.addEventListener("turbo:frame-missing", this.onMissing)
    this.element.addEventListener("turbo:before-fetch-response", this.onResponse)
    this.element.addEventListener("turbo:fetch-request-error", this.onError)
  }

  disconnect() {
    this.element.removeEventListener("turbo:before-frame-render", this.onRender)
    this.element.removeEventListener("turbo:frame-missing", this.onMissing)
    this.element.removeEventListener("turbo:before-fetch-response", this.onResponse)
    this.element.removeEventListener("turbo:fetch-request-error", this.onError)
  }

  // Só a resposta deste frame (um frame de dentro tem o próprio controller).
  missing(event) {
    if (event.target !== this.element) return
    event.preventDefault()
    this.fail()
  }

  // 4xx/5xx do próprio frame: o Turbo não processa a resposta (nem a visita de página inteira da página de erro).
  response(event) {
    if (event.target !== this.element) return
    const res = event.detail?.fetchResponse
    if (!res || res.succeeded || res.redirected) return
    event.preventDefault()
    this.fail()
  }

  fail() {
    const note = document.createElement("p")
    note.className = "ss-note ss-frame-failed"
    note.dataset.tone = "warn"
    note.setAttribute("role", "status")
    const ico = document.createElement("span")
    ico.className = "ss-note-ico"
    ico.setAttribute("aria-hidden", "true")
    ico.innerHTML = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 9v4m0 4h.01M10.3 3.9 1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0z"/></svg>'
    const text = document.createElement("span")
    text.textContent = this.failedValue
    const button = document.createElement("button")
    button.type = "button"
    button.className = "ss-btn ss-btn-ghost ss-btn-sm"
    button.textContent = this.retryValue
    button.addEventListener("click", () => this.reload())
    note.append(ico, text, button)
    this.element.removeAttribute("busy")
    this.element.removeAttribute("aria-busy")
    this.element.replaceChildren(note)
  }

  reload() {
    if (this.skeleton) this.element.replaceChildren(this.skeleton.cloneNode(true))
    this.element.reload()
  }

  wrap(event) {
    const frame = this.element
    const skel = frame.querySelector(SKEL)
    if (!skel || reduced() || document.documentElement.classList.contains("ss-reduce-motion") || !event.detail?.render) return
    const cls = this.revealValue === "fade" ? "ss-skel-in" : "ss-skel-reveal"
    const original = event.detail.render
    event.detail.render = async (current, next) => {
      const f = frame.getBoundingClientRect(), r = skel.getBoundingClientRect()
      const ghost = skel.cloneNode(true)
      ghost.classList.add("ss-skel-ghost")
      if (cls === "ss-skel-reveal") ghost.classList.add("is-sweep")
      ghost.removeAttribute("role")
      ghost.removeAttribute("aria-busy")
      ghost.setAttribute("aria-hidden", "true")
      Object.assign(ghost.style, { left: `${r.left - f.left}px`, top: `${r.top - f.top}px`, width: `${r.width}px` })
      await original(current, next)
      frame.classList.add("is-ss-revealing")
      const kids = [...frame.children]
      kids.forEach((c) => {
        c.classList.add(cls)
        // Só a animação do próprio filho (a de um descendente sobe até aqui e não pode tirar a classe antes da hora).
        const end = (e) => { if (e.target !== c) return; c.classList.remove(cls); c.removeEventListener("animationend", end) }
        c.addEventListener("animationend", end)
      })
      frame.append(ghost)
      const done = () => {
        ghost.remove()
        frame.classList.remove("is-ss-revealing")
        kids.forEach((c) => c.classList.remove(cls))
      }
      ghost.addEventListener("animationend", (e) => { if (e.target === ghost) done() }, { once: true })
      setTimeout(done, 1000)
    }
  }
}
