import DateField from "componentes_ui/controllers/ss_date_field_controller"

// v1.49.0: hora 24h (f.ss_time_br_field). O mesmo ss-date-field com kind "time": digitar 0830 vira 08:30, vale de
// 00:00 a 23:59, sem AM/PM e sem seletor; o hidden manda HH:MM (vazio ou inválido manda vazio).
export default class extends DateField {
  static values = { ...DateField.values, kind: { type: String, default: "time" } }
}
