module Ss
  # Combobox com busca: no servidor (url:, GET ?q=, devolve JSON [{id:, label:, hint:}] ou HTML
  # com <li role="option" data-value data-label>) ou local (options: [{id:, label:, hint:}]).
  # O id escolhido vai num hidden (name:); create: true oferece "Criar ‘x’" (o texto vai em create_name:
  # e o evento ss-combobox:create sai com detail.text).
  #   render Ss::ComboboxComponent.new(name: "pedido[cliente_id]", label: "Cliente", url: clientes_path(format: :json))
  #
  # v0.18: ícone ou imagem por opção, na lista e no campo (a escolhida aparece antes do texto):
  #   options: [{ id: 1, label: "Nubank", image: logo_url }, { id: 2, label: "Mercado", icon: "shopping-cart", color: "#16a34a" }]
  # icon: nome do ss_icon (a gem desenha o SVG no servidor; no JSON do url: só image: vale, por
  # segurança); color: pinta o ícone (cor do usuário, ex. a da categoria); image: URL de uma <img>
  # (logo do banco, foto do perfil; alt vazio, o rótulo já diz). input: {} passa atributos ao <input>
  # visível (title:, data: { action:, …_target: }, aria:, autofocus:, disabled:, required:).
  #
  # v0.20: with_action { … } põe botões ao lado do campo (ler código de barras, cadastrar novo); par do
  # showSsPicker(actions:). O botão é do app (Ss::IconButtonComponent com o data-action dele).
  #
  # v1.44: multiple: true escolhe vários (opt-in; sem ele o HTML e o comportamento são os de antes). Cada escolhido
  # vira um chip com × ("Remover <nome>") e um <input type=hidden name="x[]">; sempre sai também um hidden vazio com
  # o mesmo name (como o include_hidden do Rails), para tirar todos os chips mandar a lista vazia. name: ganha o []
  # se faltar; value: é a lista de ids (os chips saem na ordem dela, com o label das options:). Só options: locais
  # (url:, create: e o ícone no campo ficam fora do modo múltiplo). A escolhida some da lista; depois de escolher o
  # texto volta vazio e o foco fica no campo; Backspace com o campo vazio tira o último chip.
  #   render Ss::ComboboxComponent.new(name: "target[user_ids]", label: "Pessoas", multiple: true,
  #     options: @members.map { { id: _1.id, label: _1.name } }, value: @target.user_ids)
  #
  # v1.64.0: error: (texto ou lista) mostra o erro do servidor embaixo do campo, como o FormBuilder (opt-in; sem ele o HTML
  # é o de antes). O .ss-field ganha .is-invalid, sai <small class="ss-field-error" id="<id>_error"> depois do help, e o input
  # visível ganha aria-invalid="true" e o <id>_error no aria-describedby. Vale também no modo múltiplo.
  #   render Ss::ComboboxComponent.new(name: "visit[person_id]", label: "Cliente", url: ..., error: @visit.errors[:person])
  #
  # v1.65.0: required: true põe no rótulo o mesmo <abbr class="ss-req" title="obrigatório">*</abbr> do FormBuilder e
  # aria-required="true" no input visível (opt-in; sem ele o HTML é o de antes). Vale também no modo múltiplo.
  #   render Ss::ComboboxComponent.new(name: "transaction[person_id]", label: "Pessoa", url: ..., required: true)
  class ComboboxComponent < BaseComponent
    renders_many :actions
    attr_reader :name, :label, :placeholder, :url, :options, :create, :create_name, :value, :text, :help, :id, :multiple, :error, :required

    def initialize(name:, label:, url: nil, options: nil, value: nil, text: nil, placeholder: nil,
                   create: false, create_name: nil, help: nil, debounce: 250, min_chars: 1, id: nil, input: {},
                   multiple: false, error: nil, required: false, **rest)
      super(**rest)
      @required = required ? true : false
      @error = Array(error).map { |m| m.to_s.upcase_first }.reject(&:blank?).uniq.to_sentence.presence
      @multiple = multiple ? true : false
      name = "#{name}[]" if @multiple && !name.to_s.end_with?("[]")
      @input = input.to_h.transform_keys(&:to_sym)
      options = options&.map { |o| decorate_option(o) }
      @name, @label, @url, @options, @value, @text, @placeholder = name, label, url, options, value, text, placeholder
      @create, @create_name, @help, @debounce, @min_chars = create, create_name, help, debounce, min_chars
      @placeholder ||= ss_t("combobox.placeholder", default: "Digite para buscar…")
      @id = id || "ss-combo-#{SecureRandom.hex(3)}"
    end

    # Atributos extras do <input> visível (input:), somando data:/aria: aos do componente.
    def input_extra = @input.except(:data, :aria, :class, :id, :value, :type, :role)
    def input_data = { ss_combobox_target: "input", action: ["input->ss-combobox#search keydown->ss-combobox#key focus->ss-combobox#search blur->ss-combobox#close", @input.dig(:data, :action)].compact.join(" ") }.merge(@input[:data].to_h.except(:action).transform_keys(&:to_sym))
    def input_aria = @input[:aria].to_h

    # aria do <input> visível: describedby com o help e o erro (v1.64.0), invalid com erro; o aria: do input: soma.
    def aria_attrs
      ids = [("#{id}-help" if help), ("#{id}_error" if error)].compact
      a = { autocomplete: "list", expanded: "false", controls: "#{id}-list", describedby: ids.join(" ").presence }
      a[:invalid] = "true" if error
      a[:required] = "true" if required
      a.compact.merge(input_aria)
    end
    def input_class = [("ss-input" unless @multiple), @input[:class]].compact.join(" ").presence

    # Modo múltiplo: as opções escolhidas, na ordem do value: (id sem opção some).
    def selected_options
      ids = Array(@value).map(&:to_s).reject(&:blank?).uniq
      ids.filter_map { |v| @options.to_a.find { |o| o[:id].to_s == v } }
    end

    # O * do obrigatório (v1.65.0), o mesmo do ss_req do FormBuilder.
    def required_mark
      return "".html_safe unless required

      tag.abbr("*", class: "ss-req", title: ss_t("form.required", default: "obrigatório"))
    end

    def remove_label(o) = ss_t("combobox.remove", default: "Remover %{label}", label: o[:label])
    def chosen_label = ss_t("combobox.chosen", default: "%{label}: escolhidos", label: label)

    # A opção escolhida (para o ícone/imagem no campo).
    def selected_option
      return if @multiple || @options.blank? || @value.blank?

      @options.find { |o| (o[:id] || o["id"]).to_s == @value.to_s }
    end

    def lead_html(o)
      return "".html_safe unless o
      if o[:image].present?
        tag.img(src: o[:image], alt: "", loading: "lazy", decoding: "async")
      elsif o[:icon_svg].present?
        tag.span(o[:icon_svg].html_safe, class: "ss-combobox-ico", style: (o[:color].present? ? "--c: #{o[:color]}" : nil))
      else
        "".html_safe
      end
    end

    def lead? = selected_option&.then { |o| o[:image].present? || o[:icon_svg].present? }
    def media? = @options.to_a.any? { |o| o[:image].present? || o[:icon_svg].present? }

    def data_attrs
      d = { controller: "ss-combobox", ss_combobox_debounce_value: @debounce, ss_combobox_min_value: @min_chars,
            # Textos que o controller escreve na lista (o JS não tem texto fixo).
            ss_combobox_create_label_value: ss_t("combobox.create", default: "Criar “%{q}”"),
            ss_combobox_empty_label_value: ss_t("combobox.empty", default: "Nada encontrado"),
            ss_combobox_hint_label_value: ss_t("combobox.hint", default: "Digite para buscar") }
      d[:ss_combobox_url_value] = url if url
      d[:ss_combobox_options_value] = options.to_json if options
      d[:ss_combobox_create_value] = true if create
      if @multiple
        d[:ss_combobox_multiple_value] = true
        d[:ss_combobox_remove_label_value] = ss_t("combobox.remove", default: "Remover %{label}")
      end
      d
    end

    private

    # icon: nome vira SVG (icon_svg) desenhado aqui; color: só cor CSS simples.
    def decorate_option(o)
      o = o.to_h.transform_keys(&:to_sym)
      if o[:icon].present?
        o[:icon_svg] = (o[:icon].respond_to?(:html_safe?) && o[:icon].html_safe? ? o[:icon] : ss_icon(o[:icon].to_s, size: nil)).to_s
      end
      color = o[:color].to_s
      ok = color.match?(/\A(#[0-9a-fA-F]{3,8}|[a-z]+|(rgb|hsl|oklch)a?\([\d\s.,%\/-]+\)|var\(--[\w-]+\))\z/)
      ok ? o[:color] = color : o.delete(:color)
      o.except(:icon)
    end
  end
end
