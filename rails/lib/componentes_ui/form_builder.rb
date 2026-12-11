module ComponentesUi
  # FormBuilder da suíte: cada f.ss_* monta o campo inteiro em cima de .ss-field:
  #
  #   <%= ss_form_with model: @cliente do |f| %>
  #     <%= f.ss_text_field :nome, label: "Nome", help: "Como aparece no pedido", counter: 80 %>
  #     <%= f.ss_number_field :limite, label: "Limite", prefix: "R$", suffix: "/mês" %>
  #     <%= f.ss_select :plano, [["Mensal", "m"], ["Anual", "a"]], label: "Plano" %>
  #     <%= f.ss_check_box :ativo, label: "Ativo" %>
  #     <%= f.ss_submit "Salvar" %>
  #   <% end %>
  #
  # - Rótulo com * quando o campo é obrigatório: required: true/false nas opções vence (v1.52.0, vale sem model);
  #   sem a chave, o validates presence do model (sem if/unless/on).
  # - Erro do model inline (.ss-field-error) e .is-invalid no .ss-field; o input
  #   ganha aria-invalid e aria-describedby (ajuda/erro). Sem erro do servidor, o
  #   campo obrigatório leva "Preencha este campo." para o :user-invalid do navegador.
  # - Não usa o field_with_errors do Rails (quebraria o grid do .ss-field).
  # - v0.19: f.ss_file_field (arquivo: accept:, multiple:) e f.ss_color_field (cor livre do usuário, a
  #   amostra do navegador no desenho do campo).
  # - v0.13: wrapper_class: em todo f.ss_* vai no .ss-field (coluna de grade sem <div> a mais);
  #   ss_select(selected:) sem model; ss_submit(variant: :outline/:ghost/:danger); f.ss_fieldset
  #   agrupa campos com legenda e uma ajuda do grupo.
  # - v0.20: hide_label: true em todo f.ss_* (o rótulo fica só para o leitor de tela, .ss-sr; par do
  #   SsTextField(hideLabel:)); mask: :document (CPF/CNPJ), :phone ou :cep no f.ss_text_field/ss_telephone_field
  #   (Stimulus ss-mask; par do SsMask); f.ss_radio_buttons(checked:) marca a opção sem model (par do
  #   SsRadioGroup(value:)); o id: passado ao f.ss_check_box vale no for= do rótulo.
  # - v1.37.0: f.ss_money_field (dinheiro, par do SsMoneyField; ver o método) e o f.ss_number_field com step decimal
  #   ou "any" à direita sozinho (sem align:).
  # - v1.38.0: f.ss_file_field é a área de arrastar do Ss::FileDropComponent (mesmo markup, CSS e controller
  #   ss-file-drop) dentro do .ss-field: rótulo com *, ajuda, erro e aria como nos outros; o input fica na zona com
  #   .ss-sr (focável, nunca display:none), então o texto do navegador ("Choose File") não aparece. compact: true
  #   deixa a zona da altura de um campo (lista). Arquivo fora do accept é recusado com aviso.
  # - v1.49.0: f.ss_date_br_field e f.ss_time_br_field: data dd/mm/aaaa e hora 24h em qualquer idioma do navegador
  #   (texto com máscara + hidden com o ISO, calendário da gem em pt-BR; Stimulus ss-date-field/ss-time-field). O
  #   f.ss_date_field e o f.ss_time_field nativos (type=date/time) continuam iguais. Ver o método.
  # - v1.14.1: align: :end (ou :center) em todo f.ss_* de texto alinha o que se digita (número à direita, como a
  #   coluna da tabela); par do SsTextField(textAlign: TextAlign.end). Põe .ss-input-end/.ss-input-center no input.
  class FormBuilder < ActionView::Helpers::FormBuilder
    TEXT_KINDS = %i[text_field email_field number_field password_field telephone_field url_field search_field date_field
                    datetime_local_field time_field month_field text_area color_field].freeze

    TEXT_KINDS.each do |kind|
      define_method(:"ss_#{kind}") do |method, **opts|
        ss_field(method, opts) { |input_opts| public_send(kind, method, input_opts) }
      end
    end

    # v1.75.0: reveal: true põe o botão "Mostrar senha" (olho) no fim do campo de senha: troca o type entre password e
    # text (Stimulus ss-password), com aria-pressed e o rótulo "Mostrar senha"/"Ocultar senha". Opt-in; sem ele, igual.
    #   <%= f.ss_password_field :password, label: "Senha", reveal: true, autocomplete: "new-password" %>
    def ss_password_field(method, reveal: false, **opts)
      return ss_field(method, opts) { |io| password_field(method, io) } unless reveal

      show = ss_t("form.password_show", default: "Mostrar senha")
      hide = ss_t("form.password_hide", default: "Ocultar senha")
      ss_field(method, opts) do |io|
        io[:data] = (io[:data] || {}).merge(ss_password_target: "input")
        botao = @template.tag.button(type: "button", class: "ss-password-toggle", title: show,
                                     aria: { label: show, pressed: "false", controls: io[:id] || field_id(method) },
                                     data: { action: "ss-password#toggle", ss_password_target: "button" }) do
          @template.safe_join([@template.tag.span(@template.ss_icon("eye", size: :sm), data: { ss_password_target: "show" }),
                               @template.tag.span(@template.ss_icon("eye-off", size: :sm), hidden: true,
                                                                                         data: { ss_password_target: "hide" })])
        end
        @template.tag.div(class: "ss-password", data: { controller: "ss-password", ss_password_show_value: show,
                                                       ss_password_hide_value: hide }) do
          @template.safe_join([password_field(method, io), botao])
        end
      end
    end

    # v1.38.0: arquivo na área de arrastar (a do Ss::FileDropComponent), com prévia, nome, tamanho e remover.
    #   <%= f.ss_file_field :foto, label: "Foto", accept: "image/*", capture: "environment" %>
    #   <%= f.ss_file_field :fotos, label: "Fotos", multiple: true, accept: "image/*", compact: true %>
    # Vale toda a assinatura dos f.ss_* (label:, hide_label:, help:, required:, id:, wrapper_class:, data:) e o
    # resto vai no input (accept:, multiple:, capture:, direct_upload:). compact: true = zona baixa, numa linha.
    # v1.53.0: icon: "paper-clip" = botão de ícone no lugar da área, para a linha de um chat (o clipe ao lado do campo
    # de mensagem): o rótulo fica só para o leitor de tela (e de título), o input .ss-sr dentro do .ss-field focável e
    # o contorno de foco no botão. Sem prévia: quem mostra o arquivo escolhido é o produto (change no input).
    #   <%= f.ss_file_field :files, label: "Anexar foto ou PDF", icon: "paper-clip", accept: "image/*,application/pdf" %>
    def ss_file_field(method, compact: false, icon: nil, **opts)
      return ss_file_button(method, icon, **opts) if icon

      id = opts[:id] || field_id(method)
      label_id = "#{id}_label"
      accept = opts[:accept].presence
      wrapper_data = { controller: "ss-file-drop", ss_file_drop_remove_label_value: ss_t("file_drop.remove", default: "Remover %{name}"),
                       ss_file_drop_rejected_label_value: ss_t("file_drop.rejected", default: "Tipo não aceito: %{names}") }
      warn = @template.tag.small("", class: "ss-file-drop-warn", hidden: true, role: "status", data: { ss_file_drop_target: "warn" })
      list = @template.tag.ul("", class: "ss-file-list", "aria-live": "polite", data: { ss_file_drop_target: "list" })
      opts = opts.merge(wrapper_class: ["ss-file-drop", opts[:wrapper_class]].compact.join(" "), ss_wrapper_data: wrapper_data,
                        ss_after: @template.safe_join([warn, list]), ss_label_id: label_id, ss_bare: true)
      ss_field(method, opts) do |io|
        io[:class] = ["ss-sr", io[:class]].compact_blank.join(" ")
        io[:aria] = (io[:aria] || {}).merge(labelledby: label_id)
        io[:data] = (io[:data] || {}).merge(ss_file_drop_target: "input", action: [io.dig(:data, :action), "change->ss-file-drop#render"].compact.join(" "))
        zone_data = { ss_file_drop_target: "zone",
                      action: "dragenter->ss-file-drop#over dragover->ss-file-drop#over dragleave->ss-file-drop#leave drop->ss-file-drop#drop" }
        @template.tag.label(class: ["ss-file-drop-zone", ("is-compact" if compact)], for: id, data: zone_data) do
          @template.safe_join([ComponentesUi::FileTypes::ICON,
                               @template.tag.strong(ss_t("file_drop.hint", default: "Arraste aqui ou clique para escolher")),
                               @template.tag.small(ComponentesUi::FileTypes.text(accept)), file_field(method, io)])
        end
      end
    end

    def ss_file_button(method, icon, **opts)
      text = opts.delete(:label) || ss_human(method)
      label = @template.safe_join([@template.ss_icon(icon), @template.tag.span(text, class: "ss-sr")])
      opts = opts.merge(label:, wrapper_class: ["ss-icon-btn ss-file-btn", opts[:wrapper_class]].compact.join(" "), ss_bare: true)
      ss_field(method, opts) do |io|
        io[:class] = ["ss-sr", io[:class]].compact_blank.join(" ")
        io[:title] ||= text
        file_field(method, io)
      end
    end

    # f.ss_select :plano, opções, label:, include_blank: "Escolha…"
    # selected: (v0.13) marca a opção quando não há model (ou para sobrepor o valor dele).
    # v0.28: include_hidden: false (com multiple: true) tira o "" escondido que o Rails põe antes do select.
    def ss_select(method, choices = nil, label: nil, help: nil, include_blank: nil, prompt: nil, selected: nil, include_hidden: nil, **opts)
      select_opts = { include_blank:, prompt:, selected:, include_hidden: }.compact
      ss_field(method, opts.merge(label:, help:)) { |io| select(method, choices, select_opts, io) }
    end

    # f.ss_collection_select :cliente_id, Cliente.all, :id, :nome, label:
    def ss_collection_select(method, collection, value_method, text_method, label: nil, help: nil, include_blank: nil, prompt: nil, selected: nil, **opts)
      select_opts = { include_blank:, prompt:, selected: }.compact
      ss_field(method, opts.merge(label:, help:)) { |io| collection_select(method, collection, value_method, text_method, select_opts, io) }
    end

    # Caixa de marcar com o texto ao lado (.ss-check).
    def ss_check_box(method, label: nil, help: nil, checked_value: "1", unchecked_value: "0", wrapper_class: nil, hide_label: false, **opts)
      ss_no_wrap do
        errs = ss_errors(method)
        req = ss_required?(method, opts)
        box = check_box(method, opts.merge(ss_aria(method, errs, help, req)), checked_value, unchecked_value)
        text = label || ss_human(method)
        text = @template.tag.span(text, class: "ss-sr") if hide_label
        lbl = @template.tag.label(class: "ss-check", for: opts[:id] || field_id(method)) { @template.safe_join([box, " ", text, ss_req(req)]) }
        ss_wrap(method, errs, help, [lbl], wrapper_class:, required: req)
      end
    end

    # Grupo de opções (radio) num fieldset: f.ss_radio_buttons :tipo, [["Pessoa física", "pf"], ["Empresa", "pj"]], label:
    # v0.23.1: um 3º item na opção vai no input dela (ex. ["Bluetooth", "ble", { disabled: true }]).
    # checked: (v0.20) o valor marcado quando não há model (ou para sobrepor o dele); hide_label: a legenda só
    # para o leitor de tela.
    NO_CHECKED = Object.new.freeze

    def ss_radio_buttons(method, choices, label: nil, help: nil, inline: true, wrapper_class: nil, checked: NO_CHECKED, hide_label: false, **opts)
      ss_no_wrap do
        errs = ss_errors(method)
        req = ss_required?(method, opts)
        items = choices.map do |text, value, extra|
          value = text if value.nil?
          ropts = opts.merge(ss_aria(method, errs, help, req)).merge(extra.to_h)
          ropts[:checked] = checked.to_s == value.to_s unless checked.equal?(NO_CHECKED)
          radio = radio_button(method, value, ropts)
          @template.tag.label(class: "ss-check", for: field_id(method, value)) { @template.safe_join([radio, " ", text]) }
        end
        legend = @template.tag.legend(class: ["ss-label", ("ss-sr" if hide_label)]) { @template.safe_join([label || ss_human(method), ss_req(req)]) }
        body = @template.tag.div(class: ["ss-radio-row", ("is-stacked" unless inline)]) { @template.safe_join(items) }
        @template.tag.fieldset(class: ["ss-field", "ss-fieldset", ("is-invalid" if errs.any?), wrapper_class]) do
          @template.safe_join([legend, body, ss_help(method, help), ss_error(method, errs, req)].compact)
        end
      end
    end

    # v0.23 (par do SsFilterChip): caixa de marcar em forma de chip (.ss-chip com o input dentro; marcada fica no
    # degradê), para filtros e escolhas curtas lado a lado. Sem o .ss-field em volta: ponha num .ss-chips/flex.
    #   <%= f.ss_chip_check_box "rooms[]", label: "Sala", checked_value: "sala", unchecked_value: nil, checked: true %>
    # icon: antes do texto; o resto (id:, data:, checked:, disabled:) vai no input.
    def ss_chip_check_box(method, label: nil, checked_value: "1", unchecked_value: "0", icon: nil, **opts)
      ss_no_wrap do
        box = check_box(method, opts, checked_value, unchecked_value)
        @template.tag.label(class: "ss-chip") { @template.safe_join([box, ss_chip_icon(icon), label || ss_human(method)].compact) }
      end
    end

    # Grupo de chips de uma escolha só (radio): f.ss_chip_radio_buttons :modo, [["Limpar", "clean"], ["Aspirar", "vacuum"]],
    # label: (legenda, pode ficar só para o leitor com hide_label: true), checked: sem model.
    def ss_chip_radio_buttons(method, choices, label: nil, hide_label: false, checked: NO_CHECKED, wrapper_class: nil, **opts)
      ss_no_wrap do
        items = choices.map do |text, value|
          value = text if value.nil?
          ropts = opts.dup
          ropts[:checked] = checked.to_s == value.to_s unless checked.equal?(NO_CHECKED)
          @template.tag.label(class: "ss-chip") { @template.safe_join([radio_button(method, value, ropts), text]) }
        end
        legend = (@template.tag.legend(label, class: ["ss-label", ("ss-sr" if hide_label)]) if label)
        @template.tag.fieldset(class: ["ss-fieldset", "ss-chip-group", wrapper_class]) do
          @template.safe_join([legend, @template.tag.div(@template.safe_join(items), class: "ss-chips")].compact)
        end
      end
    end

    # v0.23.1: tema numa amostra (galeria de temas, .ss-swatch da v0.14): o rádio some e a escolhida ganha o anel.
    #   <%= f.ss_swatch_radio :theme, th.key, label: th.label, style: "--p1: …; --p2: …", size: :lg, block: true, checked: th.key == atual %>
    # dots: quantas bolinhas (4; 0 tira), bar: false tira a barra, size: :lg = .ss-swatch-lg, block: true = largura toda.
    # Com bloco, o conteúdo do bloco entra no lugar das bolinhas/barra/nome (ex. a opção "Herdar" com um ícone).
    def ss_swatch_radio(method, value, label: nil, style: nil, size: nil, block: false, dots: 4, bar: true, checked: NO_CHECKED, **opts, &content)
      ss_no_wrap do
        ropts = opts.dup
        ropts[:checked] = checked ? true : false unless checked.equal?(NO_CHECKED)
        radio = radio_button(method, value, ropts)
        body = if content
                 @template.capture(&content)
               else
                 dot_tags = Array.new(dots.to_i) { @template.tag.i }
                 @template.safe_join([(@template.tag.span(@template.safe_join(dot_tags), class: "ss-swatch-dots", "aria-hidden": "true") if dots.to_i.positive?),
                                      (@template.tag.span(class: "ss-swatch-bar", "aria-hidden": "true") if bar),
                                      (@template.tag.span(label, class: "ss-swatch-name") if label)].compact)
               end
        css = ["ss-swatch", ("ss-swatch-lg" if size.to_s == "lg"), ("is-block" if block)].compact.join(" ")
        @template.tag.label(class: css, style:, title: (label if content)) { @template.safe_join([radio, body]) }
      end
    end

    # f.ss_collection_radio_buttons :plano_id, Plano.all, :id, :nome, label:
    def ss_collection_radio_buttons(method, collection, value_method, text_method, **opts)
      ss_radio_buttons(method, collection.map { |o| [o.public_send(text_method), o.public_send(value_method)] }, **opts)
    end

    # ── v1.12.0 "Kit Brasil": os campos brasileiros (pares do SsPixKeyField, SsBoletoField, SsCepField e
    # SsDocumentField). Cada um é um f.ss_text_field com o controller dele no .ss-field e a linha de retorno embaixo
    # (.ss-br-feedback, aria-live). A conta é a do ss_br.js (a mesma do ComponentesUi::Br no servidor: valide lá
    # também). O erro vai pelo setCustomValidity, que o ss-validate do ss_form_with mostra embaixo do campo.

    # Chave Pix: detecta o tipo enquanto digita (CPF, CNPJ, telefone, e-mail, aleatória), mostra o tipo e formata ao
    # sair. type: prende num tipo (:cpf, :cnpj, :phone, :email, :random). No servidor, a chave para a API sai de
    # ComponentesUi::Br.pix_key_normalize(valor).
    def ss_pix_key(method, type: nil, label: nil, **opts)
      texts = { invalid: ss_t("br.pix_key_invalid"), types: I18n.t("componentes_ui.br.key_types") }
      ss_br_field(method, "ss-pix-key", { texts: texts.to_json, only: type.to_s },
                  opts.merge(label: label || ss_t("br.pix_key"), placeholder: opts[:placeholder] || ss_t("br.pix_key_hint"),
                             autocomplete: "off", autocapitalize: "none", spellcheck: false))
    end

    # Linha digitável do boleto: máscara (47 bancário, 48 conta de consumo; colar o código de barras de 44 vira a
    # linha), dígitos verificadores e embaixo o tipo, o valor e o vencimento. Ler o código com a câmera é do app.
    def ss_boleto(method, label: nil, **opts)
      texts = { invalid: ss_t("br.boleto_invalid"), incomplete: ss_t("br.boleto_incomplete"), bank: ss_t("br.boleto_bank"),
                collection: ss_t("br.boleto_collection"), due: ss_t("br.boleto_due"), overdue: ss_t("br.boleto_overdue"),
                no_due: ss_t("br.boleto_no_due"), no_amount: ss_t("br.boleto_no_amount"), currency: @template.ss_currency }
      ss_br_field(method, "ss-boleto", { texts: texts.to_json },
                  opts.merge(label: label || ss_t("br.boleto"), placeholder: opts[:placeholder] || ss_t("br.boleto_hint"),
                             inputmode: "numeric", autocomplete: "off", maxlength: 55, class: ["num", opts[:class]].compact.join(" ")))
    end

    # CEP com máscara e, com lookup_url: (o endpoint do produto, "/cep/%{cep}" que responde JSON { street:,
    # district:, city:, state: }), o endereço nos campos ligados: fill: { street: "cliente_logradouro", district:,
    # city:, state: } (ids dos inputs). O pacote não chama serviço externo.
    def ss_cep(method, lookup_url: nil, fill: {}, label: nil, **opts)
      texts = { looking: ss_t("br.cep_looking"), not_found: ss_t("br.cep_not_found"), invalid: ss_t("br.cep_invalid"),
                error: ss_t("br.cep_error") }
      ss_br_field(method, "ss-cep", { texts: texts.to_json, url: lookup_url.to_s, fill: fill.to_h.to_json },
                  opts.merge(label: label || ss_t("br.cep"), mask: :cep))
    end

    # CPF ou CNPJ (o mask: :document, com o CNPJ alfanumérico): detecta o tipo, confere os dígitos e, com lookup_url:
    # ("/cnpj/%{cnpj}" que responde JSON { name: "Razão social" }, 404 = não achou), mostra a razão social embaixo.
    # kind: :cpf ou :cnpj aceita um só.
    def ss_document(method, kind: :any, lookup_url: nil, label: nil, **opts)
      texts = { cpf: ss_t("br.cpf_invalid"), cnpj: ss_t("br.cnpj_invalid"), looking: ss_t("br.document_looking"),
                not_found: ss_t("br.document_not_found") }
      default_label = { "cpf" => "CPF", "cnpj" => "CNPJ" }.fetch(kind.to_s, ss_t("br.document"))
      ss_br_field(method, "ss-document", { texts: texts.to_json, kind: kind.to_s, url: lookup_url.to_s },
                  opts.merge(label: label || default_label, mask: :document, autocapitalize: "characters"))
    end

    # ── v1.37.0: dinheiro no FormBuilder (par do SsMoneyField). O markup, o CSS e o Stimulus são os do
    # Ss::MoneyInputComponent (.ss-money-input, .ss-money-box, .ss-money-view, ss-money): digita só número (empurra
    # da direita, como caixa), mostra "R$ 1.234,56" com os centavos menores e à direita, teclado numérico no celular.
    # O resto é o dos outros f.ss_*: rótulo pelo human_attribute_name com * pelo validates presence, erro do model
    # embaixo (.is-invalid, aria-invalid, aria-describedby), help:, hide_label:, wrapper_class:, required:, id:.
    #   <%= f.ss_money_field :amount %>                              # coluna decimal: o hidden manda "1234.56"
    #   <%= f.ss_money_field :price_cents, cents: true %>            # coluna em centavos: manda "123456"
    #   <%= f.ss_money_field :balance, signed: true %>               # aceita negativo (a tecla "-" inverte)
    #   <%= f.ss_money_field :paid, max: doc.remaining, value: nil %> # faixa em reais; value: sobrepõe o model
    # - O label aponta para o input visível (id = field_id, ou id:), que não tem name; só o hidden tem name
    #   (o field_name do método). Vazio manda vazio, não 0.
    # - signed: false (padrão) trava o sinal; currency: (padrão ComponentesUi.config.currency) e expression: (conta,
    #   "45+12,50") vão ao controller. min:/max: em reais: fora da faixa o ss-money marca o campo inválido pelo
    #   setCustomValidity ("O valor máximo é R$ 80,00"), que o ss-validate do ss_form_with mostra embaixo.
    # - O resto das opções (data:, placeholder:, disabled:, readonly:, autofocus:, class:) vai no input visível.
    def ss_money_field(method, label: nil, help: nil, hide_label: false, wrapper_class: nil, required: nil, id: nil,
                       value: NO_CHECKED, cents: false, signed: false, currency: nil, expression: false, min: nil, max: nil, **opts)
      ss_no_wrap do
        errs = ss_errors(method)
        currency ||= @template.ss_currency
        raw = value.equal?(NO_CHECKED) ? (object.public_send(method) if object.respond_to?(method)) : value
        amount = ss_money_cents(raw, cents:)
        text = amount.nil? ? "" : "#{'-' if amount.negative?}#{@template.ss_money(amount.abs / 100.0, currency:)}"
        hidden = if amount.nil? then ""
                 elsif cents then amount.to_s
                 else format("%s%d.%02d", amount.negative? ? "-" : "", amount.abs / 100, amount.abs % 100)
                 end
        input_id = id || field_id(method)
        required = ss_required?(method, required.nil? ? {} : { required: })
        data = (opts.delete(:data) || {}).dup
        actions = ["input->ss-money#format", "focus->ss-money#toEnd", "click->ss-money#toEnd", "keydown->ss-money#key",
                   ("blur->ss-money#settle" if expression)]
        io = opts.merge(ss_aria(method, errs, help, required))
        io[:aria] = (io[:aria] || {}).merge(describedby: [io.dig(:aria, :describedby), ("#{input_id}-result" if expression)].compact.join(" ").presence).compact
        io.delete(:aria) if io[:aria].empty?
        io = io.merge(type: "text", id: input_id, value: text, inputmode: expression ? "decimal" : "numeric", autocomplete: "off",
                      placeholder: opts.fetch(:placeholder) { @template.ss_money(0, currency:) },
                      class: ["ss-input", "ss-money", opts[:class]].compact.join(" "), required: (true if required),
                      data: data.merge(ss_money_target: "input", action: [data[:action], *actions].compact.join(" ")))
        input = @template.tag.input(**io.compact)
        view = @template.tag.span(text.empty? || expression ? "" : @template.ss_amount(text), class: "ss-money-view num", "aria-hidden": "true", data: { ss_money_target: "view" })
        box = @template.tag.div(@template.safe_join([input, view]), class: "ss-money-box")
        result = (@template.tag.small("", class: "ss-money-result num", id: "#{input_id}-result", "aria-live": "polite", data: { ss_money_target: "result" }) if expression)
        lbl = @template.tag.label(for: input_id, class: ("ss-sr" if hide_label)) { @template.safe_join([label || ss_human(method), ss_req(required)]) }
        hidden_input = @template.tag.input(type: "hidden", name: field_name(method), value: hidden, data: { ss_money_target: "hidden" })
        ctrl = { controller: "ss-money", ss_money_currency_value: currency, ss_money_signed_value: signed ? true : false,
                 ss_money_expression_value: (true if expression), ss_money_unit_value: cents ? "cents" : "decimal",
                 ss_money_zero_value: true,
                 ss_money_invalid_value: (ss_t("money_input.invalid") if expression),
                 ss_money_min_value: ss_money_limit(min), ss_money_max_value: ss_money_limit(max),
                 ss_money_min_text_value: (ss_t("money_input.min", value: "%{value}") unless min.nil?),
                 ss_money_max_text_value: (ss_t("money_input.max", value: "%{value}") unless max.nil?) }.compact
        @template.tag.div(class: ["ss-field", "ss-money-input", "is-sized", ("is-expression" if expression), ("is-invalid" if errs.any?), wrapper_class],
                          data: ctrl) do
          @template.safe_join([lbl, box, result, ss_help(method, help), ss_error(method, errs, required), hidden_input].compact)
        end
      end
    end

    # ── v1.49.0: data e hora em pt-BR (dd/mm/aaaa e 24h em qualquer idioma do navegador; par do SsDateField e do
    # SsTimeField). O f.ss_date_field e o f.ss_time_field (type=date/time nativos, que seguem o idioma do navegador)
    # continuam iguais; estes são o caminho para adotar aos poucos.
    #   <%= f.ss_date_br_field :vence_em, min: Date.current %>          # o hidden manda "2026-12-25"
    #   <%= f.ss_time_br_field :entrada, value: "08:00" %>             # o hidden manda "08:00"
    # Como o f.ss_money_field: o input visível é texto (type=text, inputmode=numeric, sem name) e o hidden leva o
    # field_name com o ISO; vazio manda vazio e só data/hora que vale chega ao hidden. O label aponta para o visível.
    # Assinatura dos f.ss_*: label:, help:, hide_label:, wrapper_class:, required: (* pelo validates presence), id:,
    # value: (sobrepõe o model; Date, Time ou "aaaa-mm-dd" / "08:00", "08:00:00", Time), disabled:, data: (vai no
    # visível; o change dele chega quando o ISO muda, já com o hidden preenchido). min:/max: (Date ou ISO, só na data)
    # ficam nos data-* do controller ss-date-field. Fora da faixa, data que não existe ou incompleta: setCustomValidity
    # com o texto da gem (componentes_ui.date_field.*), que o ss-validate mostra embaixo. A data tem o botão de
    # calendário da gem ao lado (44px, "Abrir calendário"); a hora não tem seletor.
    def ss_date_br_field(method, min: nil, max: nil, **opts)
      ss_datetime_br_field(method, :date, opts.merge(min:, max:))
    end

    def ss_time_br_field(method, **opts)
      ss_datetime_br_field(method, :time, opts)
    end

    # Botão de enviar; o texto padrão é "Salvar" (componentes_ui.form.submit).
    # variant: :primary (padrão), :outline, :ghost ou :danger (v0.13); small: true = .ss-btn-sm.
    # Máscaras do f.ss_text_field(mask:) → tamanho já formatado (v0.20).
    MASKS = { "document" => 18, "phone" => 15, "cep" => 9 }.freeze

    SUBMIT_VARIANTS = { primary: "ss-btn-primary", outline: "ss-btn-outline", ghost: "ss-btn-ghost", danger: "ss-btn-danger" }.freeze

    def ss_submit(value = nil, css: nil, variant: :primary, small: false, **opts)
      value ||= ss_t("form.submit", default: "Salvar")
      klass = ["ss-btn", SUBMIT_VARIANTS.fetch(variant.to_s.to_sym, SUBMIT_VARIANTS[:primary]), ("ss-btn-sm" if small), css].compact.join(" ")
      # v1.40.0: a espera segue o verbo do rótulo ("Ler a nota" → "Lendo…"; fora da tabela, "Salvando…").
      submit(value, { class: klass, data: { turbo_submits_with: @template.ss_submitting_text(value) } }.deep_merge(opts))
    end

    # Grupo de campos com legenda e uma ajuda do grupo (v0.13; o SsFieldGroup do Flutter):
    #   <%= f.ss_fieldset legend: "Horário", help: "Vale para todos os dias", class: "grid sm:grid-cols-2 gap-3" do %> … <% end %>
    # class: vai no corpo (a grade dos campos); wrapper_class: no fieldset.
    def ss_fieldset(legend:, help: nil, wrapper_class: nil, **opts, &block)
      body_class = opts.delete(:class)
      @ss_fieldset_seq = (@ss_fieldset_seq || 0) + 1
      id = "ss-fs-#{object_name.to_s.parameterize.presence || 'form'}-#{object_id}-#{@ss_fieldset_seq}"
      ComponentesUi::FormHelpers.fieldset_html(@template, id, legend:, help:, wrapper_class:, body_class:, &block)
    end

    private

    def ss_br_field(method, controller, values, opts)
      key = controller.tr("-", "_")
      data = { controller: }
      values.each { |k, v| data[:"#{key}_#{k}_value"] = v }
      opts[:data] = (opts[:data] || {}).merge(:"#{key}_target" => "input",
                                              action: [opts.dig(:data, :action), "input->#{controller}#check", "blur->#{controller}#leave"].compact.join(" "))
      after = @template.tag.small("", class: "ss-br-feedback", hidden: true, "aria-live": "polite", data: { :"#{key}_target" => "out" })
      ss_field(method, opts.merge(ss_wrapper_data: data, ss_after: after)) { |io| text_field(method, io) }
    end

    # v1.49.0: o campo de data/hora pt-BR (ss_date_br_field e ss_time_br_field).
    def ss_datetime_br_field(method, kind, opts)
      label = opts.delete(:label)
      help = opts.delete(:help)
      hide_label = opts.delete(:hide_label)
      wrapper_class = opts.delete(:wrapper_class)
      required = opts.delete(:required)
      id = opts.delete(:id)
      value = opts.key?(:value) ? opts.delete(:value) : NO_CHECKED
      min = opts.delete(:min)
      max = opts.delete(:max)
      disabled = opts[:disabled] ? true : nil
      date = kind == :date
      ss_no_wrap do
        errs = ss_errors(method)
        raw = value.equal?(NO_CHECKED) ? (object.public_send(method) if object.respond_to?(method)) : value
        iso = date ? ComponentesUi::FormBuilder.date_iso(raw) : ComponentesUi::FormBuilder.time_hm(raw)
        text = date && iso ? Date.iso8601(iso).strftime("%d/%m/%Y") : iso.to_s
        input_id = id || field_id(method)
        required = ss_required?(method, required.nil? ? {} : { required: })
        ctrl = date ? "ss-date-field" : "ss-time-field"
        key = ctrl.tr("-", "_")
        data = (opts.delete(:data) || {}).dup
        actions = ["input->#{ctrl}#format", "keydown->#{ctrl}#key"]
        io = opts.merge(ss_aria(method, errs, help, required))
        io = io.merge(type: "text", id: input_id, value: text, inputmode: "numeric", autocomplete: "off", maxlength: date ? 10 : 5,
                      placeholder: opts.fetch(:placeholder) { date ? ss_t("date_field.placeholder", default: "dd/mm/aaaa") : ss_t("date_field.time_placeholder", default: "hh:mm") },
                      class: ["ss-input", "num", "ss-datetime-input", opts[:class]].compact.join(" "), required: (true if required),
                      data: data.merge(:"#{key}_target" => "input", action: [data[:action], *actions].compact.join(" ")))
        input = @template.tag.input(**io.compact)
        btn = if date
                @template.tag.button(@template.ss_icon("calendar"), type: "button", class: "ss-date-btn", disabled:,
                                                                     "aria-label": ss_t("date_field.open", default: "Abrir calendário"),
                                                                     "aria-haspopup": "dialog", "aria-expanded": "false",
                                                                     data: { action: "#{ctrl}#toggle", "#{key}_target": "button" })
              end
        box = @template.tag.div(@template.safe_join([input, btn].compact), class: date ? "ss-date-box" : "ss-time-box")
        lbl = @template.tag.label(for: input_id, class: ("ss-sr" if hide_label)) { @template.safe_join([label || ss_human(method), ss_req(required)]) }
        hidden = @template.tag.input(type: "hidden", name: field_name(method), value: iso.to_s, disabled:, data: { "#{key}_target": "hidden" })
        wrapper_data = { controller: ctrl, "#{key}_texts_value": ComponentesUi::FormBuilder.datetime_texts(date).to_json }
        wrapper_data[:"#{key}_min_value"] = ComponentesUi::FormBuilder.date_iso(min) if date && min
        wrapper_data[:"#{key}_max_value"] = ComponentesUi::FormBuilder.date_iso(max) if date && max
        @template.tag.div(class: ["ss-field", date ? "ss-date-br" : "ss-time-br", "is-sized", ("is-invalid" if errs.any?), wrapper_class],
                          data: wrapper_data.compact) do
          @template.safe_join([lbl, box, ss_help(method, help), ss_error(method, errs, required), hidden].compact)
        end
      end
    end

    # Textos do ss-date-field (data-*-texts-value): erros, calendário, meses e dias da semana. Público: o
    # Ss::DateRangeComponent usa os mesmos.
    def self.datetime_texts(date)
      t = ->(k, **o) { I18n.t("componentes_ui.date_field.#{k}", **o) }
      return { time_incomplete: t.(:time_incomplete), time_invalid: t.(:time_invalid) } unless date

      { incomplete: t.(:incomplete), invalid: t.(:invalid), min: t.(:min, date: "%{date}"), max: t.(:max, date: "%{date}"),
        calendar: t.(:calendar), prev: t.(:prev), next: t.(:next), month_year: t.(:month_year, month: "%{month}", year: "%{year}"),
        day_label: t.(:day_label, day: "%{day}", month: "%{month}", year: "%{year}"),
        months: t.(:months), weekdays: t.(:weekdays), weekdays_short: t.(:weekdays_short) }
    end

    # Date, Time, DateTime ou "aaaa-mm-dd…" → "aaaa-mm-dd" (nil se vazio ou inválido). Público para o
    # Ss::DateRangeComponent usar a mesma conta.
    def self.date_iso(raw)
      return nil if raw.nil? || raw.to_s.strip.empty?
      return raw.to_date.iso8601 if raw.respond_to?(:to_date) && !raw.is_a?(String)

      Date.iso8601(raw.to_s.strip[0, 10]).iso8601
    rescue ArgumentError, Date::Error
      nil
    end

    # Time ou "8:00" / "08:00:00" → "08:00" (nil se vazio ou fora de 00:00–23:59).
    def self.time_hm(raw)
      return nil if raw.nil? || raw.to_s.strip.empty?
      return raw.strftime("%H:%M") if raw.respond_to?(:strftime)

      m = /\A(\d{1,2}):(\d{2})/.match(raw.to_s.strip)
      m && m[1].to_i <= 23 && m[2].to_i <= 59 ? format("%02d:%s", m[1].to_i, m[2]) : nil
    end

    # v1.37.0: o valor do model (ou de value:) em centavos inteiros; cents: true = já está em centavos.
    def ss_money_cents(raw, cents:)
      return nil if raw.nil? || (raw.respond_to?(:empty?) && raw.empty?)

      dec = BigDecimal(raw.to_s.strip)
      cents ? dec.round.to_i : (dec * 100).round.to_i
    rescue ArgumentError
      nil
    end

    # min:/max: em reais → "12.5" para o data-*-value (nil some).
    def ss_money_limit(v)
      return nil if v.nil? || v.to_s.strip.empty?

      BigDecimal(v.to_s).to_s("F")
    end

    # v1.37.0: step não inteiro (0.01, "0.001", 0.5) ou "any" é número decimal (alinha à direita sozinho).
    def ss_decimal_step?(step)
      return false if step.nil?
      return true if step.to_s.strip.casecmp?("any")

      dec = BigDecimal(step.to_s)
      dec.frac.nonzero? ? true : false
    rescue ArgumentError
      false
    end

    def ss_chip_icon(icon)
      return nil if icon.blank?
      return icon if icon.respond_to?(:html_safe?) && icon.html_safe?

      @template.ss_icon(icon.to_s, size: :xs)
    end

    # Monta o .ss-field: rótulo, (prefixo) input (sufixo), ajuda, contador e erro.
    def ss_field(method, opts)
      wrapper_class = opts.delete(:wrapper_class)
      label = opts.delete(:label)
      help = opts.delete(:help)
      prefix = opts.delete(:prefix)
      suffix = opts.delete(:suffix)
      counter = opts.delete(:counter)
      hide_label = opts.delete(:hide_label)
      mask = opts.delete(:mask)
      wrapper_data = opts.delete(:ss_wrapper_data) # v1.12.0: o controller do campo do Kit Brasil no .ss-field
      after = opts.delete(:ss_after)               # v1.12.0: a linha de retorno embaixo do campo
      align = opts.delete(:align)&.to_sym          # v1.14.1: :start (padrão), :end ou :center
      label_id = opts.delete(:ss_label_id)         # v1.38.0: id do rótulo (o input do ss_file_field aponta para ele)
      bare = opts.delete(:ss_bare)                 # v1.38.0: input sem .ss-input (o do ss_file_field fica na zona)
      raise ArgumentError, "align: #{align} (use :start, :end ou :center)" unless [nil, :start, :end, :center].include?(align)

      align = :end if align.nil? && ss_decimal_step?(opts[:step]) # v1.37.0: número decimal à direita sozinho
      ss_no_wrap do
        errs = ss_errors(method)
        req = ss_required?(method, opts)
        io = opts.merge(ss_aria(method, errs, help, req))
        io[:class] = [("ss-input" unless bare), ("ss-input-#{align}" if %i[end center].include?(align)), io[:class]].compact.join(" ").presence
        io[:required] = true if !io.key?(:required) && req
        if mask
          kind = mask.to_s
          raise ArgumentError, "mask: #{kind} (use :document, :phone ou :cep)" unless MASKS.key?(kind)

          io[:inputmode] ||= kind == "phone" ? "tel" : "numeric"
          io[:autocomplete] ||= { "phone" => "tel", "cep" => "postal-code" }.fetch(kind, "off")
          io[:maxlength] ||= MASKS[kind]
          io[:data] = (io[:data] || {}).merge(ss_mask_kind_value: kind,
                                              controller: [io.dig(:data, :controller), "ss-mask"].compact.join(" "),
                                              action: [io.dig(:data, :action), "input->ss-mask#format"].compact.join(" "))
        end
        if counter
          io[:maxlength] ||= counter
          io[:data] = (io[:data] || {}).merge(ss_counter_target: "input", action: [io.dig(:data, :action), "input->ss-counter#update"].compact.join(" "))
        end
        input = yield(io)
        if prefix || suffix
          input = @template.tag.div(class: "ss-affix") do
            @template.safe_join([(@template.tag.span(prefix, class: "ss-affix-pre") if prefix), input,
                                 (@template.tag.span(suffix, class: "ss-affix-suf") if suffix)].compact)
          end
        end
        lbl = @template.tag.label(for: io[:id] || field_id(method), id: label_id, class: ("ss-sr" if hide_label)) { @template.safe_join([label || ss_human(method), ss_req(req)]) }
        count = (@template.tag.small("0/#{counter}", class: "ss-counter num", data: { ss_counter_target: "output" }, "aria-live": "polite") if counter)
        ss_wrap(method, errs, help, [lbl, input, after, count].compact, counter:, wrapper_class:, data: wrapper_data, required: req)
      end
    end

    def ss_wrap(method, errs, help, parts, counter: nil, wrapper_class: nil, data: nil, required: false)
      data = (data || {}).merge(counter ? { controller: [data&.dig(:controller), "ss-counter"].compact.join(" ") } : {})
      @template.tag.div(class: ["ss-field", ("is-invalid" if errs.any?), wrapper_class], data:) do
        @template.safe_join([*parts, ss_help(method, help), ss_error(method, errs, required)].compact)
      end
    end

    def ss_help(method, help)
      @template.tag.small(help, class: "ss-field-help", id: "#{field_id(method)}_help") if help
    end

    def ss_error(method, errs, required)
      msg = errs.any? ? errs.map { |m| m.to_s.upcase_first }.uniq.to_sentence : (ss_t("form.required_error", default: "Preencha este campo.") if required)
      @template.tag.small(msg, class: "ss-field-error", id: "#{field_id(method)}_error") if msg
    end

    def ss_aria(method, errs, help, required)
      ids = []
      ids << "#{field_id(method)}_help" if help
      ids << "#{field_id(method)}_error" if errs.any? || required
      aria = {}
      aria[:describedby] = ids.join(" ") if ids.any?
      aria[:invalid] = "true" if errs.any?
      aria.any? ? { aria: } : {}
    end

    def ss_errors(method)
      return [] unless object.respond_to?(:errors)

      object.errors[method].to_a
    end

    # v1.52.0: o obrigatório efetivo. required: nas opções vence (true mostra o * mesmo sem model, como no
    # ss_form_with url:; false tira o * do campo que o model valida); sem a chave, vale o validates presence do
    # model (sem if/unless/on).
    def ss_required?(method, opts = {})
      if opts.key?(:required)
        req = opts[:required]
        return ![false, nil, "false"].include?(req)
      end
      return false unless object&.class.respond_to?(:validators_on)

      object.class.validators_on(method).any? do |v|
        v.kind == :presence && v.options.slice(:if, :unless, :on).empty?
      end
    end

    def ss_req(required)
      @template.tag.abbr("*", class: "ss-req", title: ss_t("form.required", default: "obrigatório")) if required
    end

    # Texto da gem (componentes_ui.*), com o pt-BR de reserva.
    def ss_t(key, **opts) = I18n.t("componentes_ui.#{key}", **opts)

    def ss_human(method)
      object&.class.respond_to?(:human_attribute_name) ? object.class.human_attribute_name(method) : method.to_s.humanize
    end

    def ss_no_wrap
      was = Thread.current[:componentes_ui_no_error_wrap]
      Thread.current[:componentes_ui_no_error_wrap] = true
      yield
    ensure
      Thread.current[:componentes_ui_no_error_wrap] = was
    end
  end

  # Desliga o <div class="field_with_errors"> só dentro dos f.ss_* (por thread).
  module NoErrorWrap
    private

    def object_has_errors?
      Thread.current[:componentes_ui_no_error_wrap] ? false : super
    end
  end
  ActionView::Helpers::Tags::Base.prepend(NoErrorWrap)
end
