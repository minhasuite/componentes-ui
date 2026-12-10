import { Controller } from "@hotwired/stimulus"
import { ssFormat, ssLang } from "componentes_ui/controllers/ss_intl"

// Combobox: busca no servidor (url, GET ?q=, JSON ou HTML) ou local (options = JSON [{id,label,hint}]).
// Teclado: ↑ ↓ movem, Enter escolhe, Esc fecha. aria-activedescendant aponta a opção ativa.
// v1.44: multiple (data-ss-combobox-multiple-value): cada escolhido vira um chip (.ss-tag) com hidden name="x[]";
// a escolhida some da lista, o campo volta vazio com o foco nele e Backspace no campo vazio tira o último chip.
export default class extends Controller {
  static targets = ["input", "list", "hidden", "created", "lead", "chips"]
  static values = { url: String, options: Array, create: Boolean, debounce: { type: Number, default: 250 }, min: { type: Number, default: 1 },
                    multiple: Boolean, removeLabel: { type: String, default: "Remover %{label}" },
                    // Textos vindos do componente (I18n do Rails); %{q} = o que foi digitado.
                    createLabel: { type: String, default: "Criar “%{q}”" }, emptyLabel: { type: String, default: "Nada encontrado" },
                    hintLabel: { type: String, default: "Digite para buscar" } }

  connect() { this.active = -1; this.seq = 0; if (this.hiddenTarget.value) this.chosen = this.inputTarget.value.trim() }
  disconnect() { clearTimeout(this.timer); this.abort?.abort() }

  search() {
    clearTimeout(this.timer)
    const q = this.inputTarget.value.trim()
    if (this.hiddenTarget.value && q !== this.chosen) this.setValue("", "")
    if (q.length < this.minValue) { if (!this.optionsValue.length || q.length) return this.close(); }
    if (this.urlValue) this.timer = setTimeout(() => this.remote(q), this.debounceValue)
    else this.renderItems(this.localMatch(q), q, true)
  }

  localMatch(q) {
    const f = (s) => (s || "").toString().normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase()
    const n = f(q)
    const taken = this.chosenIds
    return this.optionsValue.filter((o) => !taken.has(String(o.id ?? o.value ?? "")) && (f(o.label).includes(n) || f(o.hint).includes(n))).slice(0, 50)
  }

  async remote(q) {
    this.abort?.abort()
    this.abort = new AbortController()
    const seq = ++this.seq
    const url = new URL(this.urlValue, location.href)
    url.searchParams.set("q", q)
    this.inputTarget.setAttribute("aria-busy", "true")
    try {
      const res = await fetch(url, { headers: { Accept: "application/json, text/html" }, signal: this.abort.signal })
      if (seq !== this.seq) return
      const type = res.headers.get("content-type") || ""
      if (type.includes("json")) this.renderItems(await res.json(), q)
      else { this.listTarget.innerHTML = await res.text(); this.decorate(q) }
    } catch (e) {
      if (e.name !== "AbortError") this.renderItems([], q)
    } finally { this.inputTarget.removeAttribute("aria-busy") }
  }

  // v0.18: ícone (SVG desenhado pela gem, só nas opções locais) ou imagem (URL) antes do rótulo.
  media(o, local) {
    if (o.image) {
      const img = document.createElement("img")
      img.src = o.image; img.alt = ""; img.loading = "lazy"; img.decoding = "async"
      return img
    }
    if (local && o.icon_svg) {
      const span = document.createElement("span")
      span.className = "ss-combobox-ico"
      span.innerHTML = o.icon_svg
      if (o.color) span.style.setProperty("--c", o.color)
      return span
    }
    return null
  }

  renderItems(items, q, local = false) {
    this.listTarget.replaceChildren(...items.map((o) => {
      const li = document.createElement("li")
      li.setAttribute("role", "option")
      li.dataset.value = o.id ?? o.value ?? ""
      li.dataset.label = o.label
      const m = this.media(o, local)
      if (m) { m.setAttribute("aria-hidden", "true"); m.classList.add("ss-combobox-media"); li.append(m) }
      li.append(this.highlight(o.label, q))
      if (o.hint) { const s = document.createElement("small"); s.textContent = o.hint; li.append(s) }
      return li
    }))
    this.decorate(q)
  }

  // Ids, "Criar ‘x’" e vazio, valem para lista local, JSON ou HTML do servidor.
  decorate(q) {
    const base = this.inputTarget.id
    let opts = [...this.listTarget.querySelectorAll('[role="option"]')]
    if (this.multipleValue) { const taken = this.chosenIds; opts = opts.filter((o) => (taken.has(o.dataset.value) ? (o.remove(), false) : true)) }
    if (this.createValue && q && !opts.some((o) => (o.dataset.label || "").toLocaleLowerCase(ssLang()) === q.toLocaleLowerCase(ssLang()))) {
      const li = document.createElement("li")
      li.setAttribute("role", "option"); li.dataset.create = q; li.className = "is-create"
      li.textContent = ssFormat(this.createLabelValue, { q })
      this.listTarget.append(li)
      opts = [...opts, li]
    }
    if (!opts.length) {
      const li = document.createElement("li"); li.className = "ss-combobox-empty"; li.textContent = q ? this.emptyLabelValue : this.hintLabelValue
      this.listTarget.append(li)
    }
    opts.forEach((o, i) => { o.id = `${base}-opt-${i}`; o.setAttribute("aria-selected", "false") })
    this.active = -1
    this.open()
    if (opts.length) this.move(0)
  }

  highlight(text, q) {
    const frag = document.createDocumentFragment()
    const span = document.createElement("span")
    const i = q ? text.toLowerCase().indexOf(q.toLowerCase()) : -1
    if (i < 0) { span.textContent = text; frag.append(span); return frag }
    const mark = document.createElement("mark"); mark.textContent = text.slice(i, i + q.length)
    span.append(text.slice(0, i), mark, text.slice(i + q.length))
    frag.append(span)
    return frag
  }

  get options() { return [...this.listTarget.querySelectorAll('[role="option"]')] }

  key(e) {
    const opts = this.options
    if (e.key === "ArrowDown") { e.preventDefault(); if (this.listTarget.hidden) return this.search(); this.move(Math.min(this.active + 1, opts.length - 1)) }
    else if (e.key === "ArrowUp") { e.preventDefault(); this.move(Math.max(this.active - 1, 0)) }
    else if (e.key === "Enter" && !this.listTarget.hidden && opts[this.active]) { e.preventDefault(); this.choose(opts[this.active]) }
    else if (e.key === "Escape" && !this.listTarget.hidden) { e.preventDefault(); this.close() }
    else if (e.key === "Backspace" && this.multipleValue && !this.inputTarget.value) {
      const last = this.chips.at(-1)
      if (last) { e.preventDefault(); this.drop(last) }
    }
  }

  move(i) {
    const opts = this.options
    opts.forEach((o, n) => o.setAttribute("aria-selected", n === i ? "true" : "false"))
    this.active = i
    const cur = opts[i]
    if (cur) { this.inputTarget.setAttribute("aria-activedescendant", cur.id); cur.scrollIntoView({ block: "nearest" }) }
    else this.inputTarget.removeAttribute("aria-activedescendant")
  }

  hold(e) { e.preventDefault() } // não perde o foco ao clicar na lista
  pick(e) { const li = e.target.closest('[role="option"]'); if (li) this.choose(li) }

  choose(li) {
    if (this.multipleValue) return this.add(li.dataset.value, li.dataset.label || li.textContent.trim())
    if (li.dataset.create !== undefined) {
      const text = li.dataset.create
      this.setValue("", text)
      if (this.hasCreatedTarget) this.createdTarget.value = text
      this.dispatch("create", { detail: { text } })
    } else {
      if (this.hasCreatedTarget) this.createdTarget.value = ""
      this.setValue(li.dataset.value, li.dataset.label || li.textContent.trim())
      this.dispatch("change", { detail: { value: li.dataset.value, label: this.chosen } })
    }
    this.close()
  }

  setValue(id, label) {
    this.hiddenTarget.value = id
    this.syncLead(id)
    this.chosen = label
    if (label) this.inputTarget.value = label
    this.hiddenTarget.dispatchEvent(new Event("change", { bubbles: true }))
  }

  // Ícone/imagem da escolhida no campo (só opções locais).
  syncLead(id) {
    if (!this.hasLeadTarget) return
    const o = id !== "" && id != null ? this.optionsValue.find((x) => String(x.id ?? x.value) === String(id)) : null
    const m = o ? this.media(o, true) : null
    this.leadTarget.replaceChildren(...(m ? [m] : []))
    this.leadTarget.parentElement.classList.toggle("has-lead", !!m)
  }

  // ── Modo múltiplo ──
  get chips() { return this.hasChipsTarget ? [...this.chipsTarget.querySelectorAll(".ss-tag")] : [] }
  get chosenIds() { return new Set(this.chips.map((c) => c.dataset.value)) }
  get values() { return this.chips.map((c) => c.dataset.value) }

  add(value, label) {
    if (value === undefined || value === "" || !this.hasChipsTarget) return
    if (!this.chosenIds.has(value)) {
      const li = document.createElement("li")
      li.className = "ss-tag"; li.dataset.value = value
      const span = document.createElement("span"); span.textContent = label
      const btn = document.createElement("button")
      btn.type = "button"; btn.textContent = "×"; btn.dataset.action = "ss-combobox#remove"
      btn.setAttribute("aria-label", ssFormat(this.removeLabelValue, { label }))
      const hidden = document.createElement("input")
      hidden.type = "hidden"; hidden.name = this.hiddenTarget.name; hidden.value = value
      li.append(span, btn, hidden)
      this.chipsTarget.append(li)
      this.changed()
    }
    this.inputTarget.value = ""
    this.inputTarget.focus()
    this.search()
  }

  remove(e) {
    e.preventDefault(); e.stopPropagation()
    const li = e.target.closest(".ss-tag")
    if (li) this.drop(li)
  }

  // Tirar um chip devolve o foco ao campo sem abrir a lista (o focus do campo abriria); aberta, ela se atualiza.
  drop(li) {
    const open = !this.listTarget.hidden
    li.remove()
    this.changed()
    this.inputTarget.focus()
    if (open) this.search()
    else this.close()
  }

  changed() {
    this.dispatch("change", { detail: { values: this.values } })
    this.hiddenTarget.dispatchEvent(new Event("change", { bubbles: true }))
  }

  // Clique no espaço livre da caixa (fora dos chips) leva ao campo.
  focus(e) { if (e.target === e.currentTarget) this.inputTarget.focus() }

  open() { this.listTarget.hidden = false; this.inputTarget.setAttribute("aria-expanded", "true") }
  close() {
    this.listTarget.hidden = true
    this.inputTarget.setAttribute("aria-expanded", "false")
    this.inputTarget.removeAttribute("aria-activedescendant")
  }
}
