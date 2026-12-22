import { Controller } from "@hotwired/stimulus"
import { haptic } from "componentes_ui/controllers/ss_haptics_controller"

// v1.14.0 · Ss::SuccessCheckComponent (par do SsSuccessCheck): quando aparece, o check se desenha (CSS: .is-drawn)
// com a vibração de sucesso e, com sound, o gancho do som: `ss:sound` { name: "success" } no window, que o produto
// ouve e toca (window.addEventListener("ss:sound", (e) => meuAudio[e.detail.name]?.play())). O pacote não traz áudio.
// As peças que terminam em ✓ (MorphButton, SwipeToConfirm, PixCard) chamam o ssSuccess daqui.
//
// v1.92.0 · loading: o arco gira (CSS: .is-loading) e o check não toca ao aparecer. done() (ação
// ss-success-check#done ou evento "ss-success-check:done" no elemento) congela o arco no ângulo em que está, fecha até
// 360° e então desenha o ✓ (.is-closed); no fim, "ss-success-check:drawn". start() volta ao carregando.
export function ssSuccess(el, { sound = false, vibrate = true } = {}) {
  if (vibrate) haptic("success")
  if (sound) window.dispatchEvent(new CustomEvent("ss:sound", { detail: { name: "success", source: el } }))
}

const reduced = () => window.matchMedia?.("(prefers-reduced-motion: reduce)").matches

// Duração de um token --ss-dur-* (".28s" → 280).
export function ssDuration(el, name, fallback) {
  const v = getComputedStyle(el).getPropertyValue(name).trim()
  const n = parseFloat(v)
  if (!Number.isFinite(n)) return fallback
  return v.endsWith("ms") ? n : n * 1000
}

// Ângulo (graus) em que um arco girando pelo CSS está agora: a fase da animação pela Web Animations API.
// `base` é o ângulo do começo da volta; `name` o nome do @keyframes.
export function ssSpinAngle(el, name, base = 0) {
  const a = el.getAnimations?.().find((x) => x.animationName === name)
  const dur = Number(a?.effect?.getTiming?.().duration)
  const t = Number(a?.currentTime)
  if (!a || !Number.isFinite(dur) || dur <= 0 || !Number.isFinite(t)) return base
  return base + 360 * ((t % dur) / dur)
}

// Fecha o arco (stroke-dasharray de `from` até o círculo inteiro `full`), congelado no ângulo `angle`.
// Devolve a promessa do fim (na hora com reduzir movimento).
export function ssCloseArc(el, { angle, from, full = 1, duration }) {
  el.style.rotate = `${angle}deg`
  el.style.strokeDasharray = `${full} ${full}`
  if (reduced() || !el.animate) return Promise.resolve()
  const anim = el.animate([{ strokeDasharray: `${from} ${full}` }, { strokeDasharray: `${full} ${full}` }],
    { duration, easing: "cubic-bezier(.2, 0, 0, 1)" })
  return anim.finished.catch(() => {})
}

export default class extends Controller {
  static values = { sound: Boolean, haptic: { type: Boolean, default: true }, loading: Boolean, label: String, loadingLabel: String }

  connect() {
    if (this.loadingValue) return
    // Toca uma vez, quando fica visível (entra na tela ou o pai deixa de estar escondido).
    this.io = new IntersectionObserver((entries) => {
      if (!entries.some((e) => e.isIntersecting)) return
      this.io.disconnect()
      this.play()
    })
    this.io.observe(this.element)
  }

  disconnect() {
    this.io?.disconnect()
    clearTimeout(this.drawTimer)
  }

  play() {
    this.element.classList.remove("is-drawn")
    void this.element.offsetWidth
    this.element.classList.add("is-drawn")
    ssSuccess(this.element, { sound: this.soundValue, vibrate: this.hapticValue })
  }

  get circle() { return this.element.querySelector(".ss-sc-circle") }

  // v1.92.0: a conclusão do carregando (uma vez até o próximo start).
  done() {
    const el = this.element
    if (!el.classList.contains("is-loading")) return
    const c = this.circle
    const determinate = el.classList.contains("is-determinate")
    const v = Math.min(1, Math.max(0, parseFloat(getComputedStyle(el).getPropertyValue("--v")) || 0))
    const angle = determinate || reduced() ? -90 : ssSpinAngle(c, "ss-sc-spin", -90)
    const from = determinate ? v : (reduced() ? .3 : .28)
    el.classList.remove("is-loading", "is-determinate")
    el.classList.add("is-closing")
    el.removeAttribute("aria-busy")
    el.setAttribute("aria-label", this.labelValue)
    ssSuccess(el, { sound: this.soundValue, vibrate: this.hapticValue })
    const token = (this.token = (this.token || 0) + 1)
    ssCloseArc(c, { angle, from, duration: ssDuration(el, "--ss-dur-medium", 280) }).then(() => {
      if (token !== this.token || !el.isConnected) return
      el.classList.remove("is-closing")
      el.classList.add("is-closed")
      // O ✓ (medium) e o pulinho (indicator, depois do medium): o par do onDone do Flutter.
      const draw = reduced() ? 0 : ssDuration(el, "--ss-dur-medium", 280) + ssDuration(el, "--ss-dur-indicator", 460)
      this.drawTimer = setTimeout(() => el.dispatchEvent(new CustomEvent("ss-success-check:drawn", { bubbles: true })), draw)
    })
  }

  // v1.92.0: de volta ao carregando (sem disparar nada).
  start() {
    const el = this.element
    this.token = (this.token || 0) + 1
    clearTimeout(this.drawTimer)
    const c = this.circle
    c.getAnimations?.().forEach((a) => { if (!a.animationName) a.cancel() })
    c.style.removeProperty("rotate")
    c.style.removeProperty("stroke-dasharray")
    el.classList.remove("is-closing", "is-closed", "is-drawn")
    el.classList.add("is-loading")
    if (el.style.getPropertyValue("--v")) el.classList.add("is-determinate")
    el.setAttribute("aria-busy", "true")
    if (this.loadingLabelValue) el.setAttribute("aria-label", this.loadingLabelValue)
  }
}
