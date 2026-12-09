module ComponentesUi
  # v1.38.0: a linha de tipos da área de arrastar (f.ss_file_field e Ss::FileDropComponent) em texto de gente:
  # "image/jpeg,image/png,application/pdf" → "Tipos: JPG, PNG, PDF"; "image/*" → "Tipos: imagens".
  module FileTypes
    ICON = %(<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path stroke-linecap="round" stroke-linejoin="round" d="M12 16V4m0 0-4.5 4.5M12 4l4.5 4.5M4 15v3a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-3"/></svg>).html_safe

    MIME = { "jpeg" => "JPG", "jpg" => "JPG", "svg+xml" => "SVG", "x-pkcs12" => "PFX", "plain" => "TXT",
             "vnd.openxmlformats-officedocument.spreadsheetml.sheet" => "XLSX", "vnd.ms-excel" => "XLS",
             "vnd.openxmlformats-officedocument.wordprocessingml.document" => "DOCX", "msword" => "DOC" }.freeze

    module_function

    # Os nomes curtos, sem repetir (".xml,text/xml,application/xml" → ["XML"]).
    def names(accept)
      accept.to_s.split(",").map(&:strip).reject(&:empty?).map { |a| name(a) }.uniq
    end

    def name(token)
      t = token.downcase
      return t.delete_prefix(".").upcase if t.start_with?(".")
      return I18n.t("componentes_ui.file_drop.#{t.split('/').first}_any", default: t) if t.end_with?("/*")

      sub = t.split("/", 2).last.to_s
      MIME.fetch(sub) { sub.split(/[.+-]/).last.to_s.upcase }
    end

    def text(accept)
      list = names(accept)
      return I18n.t("componentes_ui.file_drop.any_type", default: "Qualquer tipo de arquivo") if list.empty?

      I18n.t("componentes_ui.file_drop.types", default: "Tipos: %{types}", types: list.join(", "))
    end
  end
end
