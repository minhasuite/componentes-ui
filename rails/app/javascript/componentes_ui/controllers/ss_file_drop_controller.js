import { Controller } from "@hotwired/stimulus"
import { ssFormat, ssNumber } from "componentes_ui/controllers/ss_intl"

// Arrastar e soltar: põe os arquivos no <input type=file>, mostra prévia, tamanho e progresso.
// Com Active Storage (data-direct-upload-url), a barra segue os eventos direct-upload:*.
// v1.38.0: arquivo fora do accept (arrastado ou escolhido em "Todos os arquivos" no seletor) não entra no input e o
// aviso (target warn) diz qual foi; se nada da escolha servia, fica o que já estava escolhido. Usado também pelo
// f.ss_file_field, dentro do .ss-field.
export default class extends Controller {
  static targets = ["zone", "input", "list", "warn"]
  // Texto do botão de tirar (I18n do componente); %{name} = nome do arquivo. rejectedLabel: %{names} = os recusados.
  static values = { removeLabel: { type: String, default: "Remover %{name}" },
                    rejectedLabel: { type: String, default: "Tipo não aceito: %{names}" } }

  connect() {
    this.onUpload = this.upload.bind(this)
    ;["direct-upload:initialize", "direct-upload:start", "direct-upload:progress", "direct-upload:error", "direct-upload:end"]
      .forEach((t) => this.element.addEventListener(t, this.onUpload))
  }

  disconnect() {
    ;["direct-upload:initialize", "direct-upload:start", "direct-upload:progress", "direct-upload:error", "direct-upload:end"]
      .forEach((t) => this.element.removeEventListener(t, this.onUpload))
    this.urls?.forEach((u) => URL.revokeObjectURL(u))
  }

  over(e) { e.preventDefault(); this.zoneTarget.classList.add("is-over") }
  leave(e) { if (!this.zoneTarget.contains(e.relatedTarget)) this.zoneTarget.classList.remove("is-over") }

  drop(e) {
    e.preventDefault()
    this.zoneTarget.classList.remove("is-over")
    const files = [...e.dataTransfer.files]
    const incoming = files.filter((f) => this.accepts(f))
    this.rejected = files.filter((f) => !this.accepts(f))
    if (!incoming.length) return this.warn()
    const dt = new DataTransfer()
    const keep = this.inputTarget.multiple ? [...this.inputTarget.files] : []
    ;[...keep, ...(this.inputTarget.multiple ? incoming : incoming.slice(0, 1))].forEach((f) => dt.items.add(f))
    this.inputTarget.files = dt.files
    this.inputTarget.dispatchEvent(new Event("change", { bubbles: true }))
  }

  accepts(file) {
    const accept = this.inputTarget.accept
    if (!accept) return true
    return accept.split(",").map((s) => s.trim().toLowerCase()).some((a) =>
      a.startsWith(".") ? file.name.toLowerCase().endsWith(a) : a.endsWith("/*") ? file.type.startsWith(a.slice(0, -1)) : file.type === a)
  }

  // Aviso dos recusados (some na próxima escolha válida ou ao remover).
  warn() {
    const names = (this.rejected || []).map((f) => f.name)
    this.rejected = []
    if (!this.hasWarnTarget) return
    this.warnTarget.textContent = names.length ? ssFormat(this.rejectedLabelValue, { names: names.join(", ") }) : ""
    this.warnTarget.hidden = !names.length
  }

  // O seletor do sistema deixa escolher fora do accept ("Todos os arquivos"): tira os recusados do input; sem nenhum
  // válido, volta o que estava antes.
  sift() {
    const all = [...this.inputTarget.files]
    const bad = all.filter((f) => !this.accepts(f))
    if (!bad.length) return
    this.rejected = [...(this.rejected || []), ...bad]
    const good = all.filter((f) => this.accepts(f))
    const dt = new DataTransfer()
    ;(good.length ? good : this.current || []).forEach((f) => dt.items.add(f))
    this.inputTarget.files = dt.files
  }

  render() {
    this.sift()
    this.warn()
    this.current = [...this.inputTarget.files]
    this.urls?.forEach((u) => URL.revokeObjectURL(u))
    this.urls = []
    this.listTarget.replaceChildren(...[...this.inputTarget.files].map((f, i) => {
      const li = document.createElement("li")
      li.className = "ss-file"
      li.dataset.key = `${f.name}|${f.size}`
      const thumb = document.createElement("span"); thumb.className = "ss-file-thumb"; thumb.setAttribute("aria-hidden", "true")
      if (f.type.startsWith("image/")) {
        const img = document.createElement("img"); const u = URL.createObjectURL(f); this.urls.push(u); img.src = u; img.alt = ""
        thumb.append(img)
      } else thumb.textContent = (f.name.split(".").pop() || "?").slice(0, 4).toUpperCase()
      const main = document.createElement("span"); main.className = "ss-file-main"
      const name = document.createElement("b"); name.textContent = f.name
      const size = document.createElement("small"); size.className = "num"; size.textContent = this.size(f.size)
      const bar = document.createElement("span"); bar.className = "ss-progress ss-file-progress"
      const fill = document.createElement("span"); fill.className = "ss-progress-bar"; fill.style.width = "0%"; bar.append(fill)
      main.append(name, size, bar)
      const rm = document.createElement("button")
      rm.type = "button"; rm.className = "ss-file-remove"; rm.textContent = "×"; rm.setAttribute("aria-label", ssFormat(this.removeLabelValue, { name: f.name }))
      rm.addEventListener("click", () => this.remove(i))
      li.append(thumb, main, rm)
      return li
    }))
    this.dispatch("change", { detail: { files: [...this.inputTarget.files] } })
  }

  remove(index) {
    const dt = new DataTransfer()
    ;[...this.inputTarget.files].forEach((f, i) => { if (i !== index) dt.items.add(f) })
    this.inputTarget.files = dt.files
    this.render()
  }

  // Eventos do Active Storage: detail = { id, file, progress, error }.
  upload(e) {
    const { file, progress, error } = e.detail || {}
    if (!file) return
    const li = this.listTarget.querySelector(`[data-key="${CSS.escape(`${file.name}|${file.size}`)}"]`)
    if (!li) return
    const bar = li.querySelector(".ss-progress-bar")
    if (e.type === "direct-upload:start") li.classList.add("is-uploading")
    if (e.type === "direct-upload:progress") bar.style.width = `${progress}%`
    if (e.type === "direct-upload:error") { e.preventDefault(); li.classList.add("is-error"); li.querySelector("small").textContent = error }
    if (e.type === "direct-upload:end") { bar.style.width = "100%"; li.classList.remove("is-uploading"); li.classList.add("is-done") }
  }

  size(b) {
    if (b < 1024) return `${b} B`
    if (b < 1048576) return `${ssNumber(Math.round(b / 1024))} KB`
    return `${ssNumber(b / 1048576, 1)} MB`
  }
}
