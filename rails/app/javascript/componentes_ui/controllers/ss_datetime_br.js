// v1.49.0: a conta da data e da hora em pt-BR do f.ss_date_br_field e do f.ss_time_br_field (ss-date-field,
// ss-time-field, ss-date-range). Sem DOM e sem Stimulus: o rails/sample/test/js/ss_datetime_check.mjs roda isto no
// node, em America/Sao_Paulo e em UTC.
// - Sempre dd/mm/aaaa e 24h, qualquer que seja o idioma do navegador; o formulário manda ISO (aaaa-mm-dd, HH:MM).
// - Nada de new Date("aaaa-mm-dd") (vira meia-noite UTC e, no Brasil, o dia anterior): a data é conta por partes
//   (ano, mês, dia) e o dia da semana sai do Date.UTC, que não depende do fuso.

const pad = (n, size = 2) => String(n).padStart(size, "0")
const digits = (s) => String(s ?? "").replace(/\D/g, "")

export const ssLeapYear = (y) => (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0
export const ssDaysInMonth = (y, m) => [31, ssLeapYear(y) ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1]

// "2026-03-05" → { y: 2026, m: 3, d: 5 } (null se não for uma data que existe).
export function ssIsoParts(iso) {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(String(iso ?? "").trim())
  if (!m) return null
  const p = { y: +m[1], m: +m[2], d: +m[3] }
  return ssValidParts(p) ? p : null
}

export const ssValidParts = ({ y, m, d }) => y >= 1000 && m >= 1 && m <= 12 && d >= 1 && d <= ssDaysInMonth(y, m)
export const ssIso = ({ y, m, d }) => `${pad(y, 4)}-${pad(m)}-${pad(d)}`
export const ssBr = ({ y, m, d }) => `${pad(d)}/${pad(m)}/${pad(y, 4)}`

// "2026-03-05" → "05/03/2026"; o que não for ISO volta vazio.
export function ssIsoToBr(iso) {
  const p = ssIsoParts(iso)
  return p ? ssBr(p) : ""
}

// Hoje no relógio local (o dia que a pessoa vê no calendário dela).
export function ssToday(now = new Date()) {
  return { y: now.getFullYear(), m: now.getMonth() + 1, d: now.getDate() }
}

// Some n dias por partes (Date.UTC só para a conta; o resultado não depende do fuso).
export function ssAddDays(p, n) {
  const t = new Date(Date.UTC(p.y, p.m - 1, p.d + n))
  return { y: t.getUTCFullYear(), m: t.getUTCMonth() + 1, d: t.getUTCDate() }
}

// Mesmo dia n meses depois (31/01 + 1 mês = 28 ou 29/02).
export function ssAddMonths(p, n) {
  const idx = p.y * 12 + (p.m - 1) + n
  const y = Math.floor(idx / 12), m = (idx % 12) + 1
  return { y, m, d: Math.min(p.d, ssDaysInMonth(y, m)) }
}

// 0 = domingo … 6 = sábado.
export const ssWeekday = (p) => new Date(Date.UTC(p.y, p.m - 1, p.d)).getUTCDay()

// O mês do calendário: semanas de domingo a sábado, com os dias de fora do mês como null.
export function ssMonthWeeks(y, m) {
  const first = ssWeekday({ y, m, d: 1 })
  const cells = Array(first).fill(null)
  for (let d = 1; d <= ssDaysInMonth(y, m); d++) cells.push({ y, m, d })
  while (cells.length % 7) cells.push(null)
  const weeks = []
  for (let i = 0; i < cells.length; i += 7) weeks.push(cells.slice(i, i + 7))
  return weeks
}

// Máscara: só dígitos, as barras entram sozinhas (25122026 → 25/12/2026). Texto inteiro de fora (colar, valor
// posto por código; paste: true, o padrão) também aceita ISO (2026-12-25) e d/m/aaaa (5/3/2026). Enquanto digita ou
// apaga (paste: false) é só a máscara: apagar o 2 de 25/12/2026 dá 25/12/026, não 25/01/2026.
export function ssDateMask(text, { paste = true } = {}) {
  const s = String(text ?? "").trim()
  const iso = paste && /^(\d{4})-(\d{1,2})-(\d{1,2})$/.exec(s)
  if (iso) return `${pad(+iso[3])}/${pad(+iso[2])}/${iso[1]}`
  const loose = paste && /^(\d{1,2})[/.-](\d{1,2})[/.-](\d{4})$/.exec(s)
  if (loose) return `${pad(+loose[1])}/${pad(+loose[2])}/${loose[3]}`
  const raw = digits(s).slice(0, 8)
  if (raw.length <= 2) return raw
  if (raw.length <= 4) return `${raw.slice(0, 2)}/${raw.slice(2)}`
  return `${raw.slice(0, 2)}/${raw.slice(2, 4)}/${raw.slice(4)}`
}

// Confere o texto do campo: { iso, error } com error null (válido ou vazio), "incomplete", "invalid", "min" ou "max".
// min/max em ISO (vazio = sem limite). O iso só vem preenchido quando a data vale.
export function ssDateCheck(text, { min = "", max = "" } = {}) {
  const raw = digits(text)
  if (!raw) return { iso: "", error: null }
  if (raw.length < 8) return { iso: "", error: "incomplete" }
  const p = { d: +raw.slice(0, 2), m: +raw.slice(2, 4), y: +raw.slice(4, 8) }
  if (!ssValidParts(p)) return { iso: "", error: "invalid" }
  const iso = ssIso(p)
  if (min && ssIsoParts(min) && iso < min) return { iso: "", error: "min" }
  if (max && ssIsoParts(max) && iso > max) return { iso: "", error: "max" }
  return { iso, error: null }
}

// Hora 24h: 0830 → 08:30; colar 8:30 vira 08:30 (paste: false, enquanto digita, é só a máscara).
export function ssTimeMask(text, { paste = true } = {}) {
  const s = String(text ?? "").trim()
  const loose = paste && /^(\d{1,2})[:h.](\d{2})(?::\d{2})?$/i.exec(s)
  if (loose) return `${pad(+loose[1])}:${loose[2]}`
  const raw = digits(s).slice(0, 4)
  return raw.length <= 2 ? raw : `${raw.slice(0, 2)}:${raw.slice(2)}`
}

// { value: "HH:MM" ou "", error: null | "incomplete" | "invalid" }. Vale de 00:00 a 23:59.
export function ssTimeCheck(text) {
  const raw = digits(text)
  if (!raw) return { value: "", error: null }
  if (raw.length < 4) return { value: "", error: "incomplete" }
  const h = +raw.slice(0, 2), mi = +raw.slice(2, 4)
  if (h > 23 || mi > 59) return { value: "", error: "invalid" }
  return { value: `${pad(h)}:${pad(mi)}`, error: null }
}

// "08:00:00" / "8:00" → "08:00" (o valor que vem do servidor); o resto volta vazio.
export function ssTimeValue(v) {
  const m = /^(\d{1,2}):(\d{2})/.exec(String(v ?? "").trim())
  return m && +m[1] <= 23 && +m[2] <= 59 ? `${pad(+m[1])}:${m[2]}` : ""
}

// Onde fica o cursor depois de reformatar: logo após o n-ésimo dígito.
export function ssCaretAfterDigits(text, n) {
  if (n <= 0) return 0
  let seen = 0
  for (let i = 0; i < text.length; i++) if (/\d/.test(text[i]) && ++seen === n) return i + 1
  return text.length
}
