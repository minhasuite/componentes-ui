require "erb"
require "date"
require "securerandom"
require "i18n"
require "componentes_ui/icons"
require "componentes_ui/amount_expression"

module ComponentesUi
  # Helpers de view para as peças que precisam de conta (pontos, matiz).
  # Entram em todas as views do app (ver Engine). Mesma conta do Flutter.
  module Helpers
    # Símbolo de cada moeda (ISO 4217). Fora do mapa, sai o próprio código ("CHF 10,00").
    CURRENCY_SYMBOLS = {
      "BRL" => "R$", "USD" => "US$", "EUR" => "€", "GBP" => "£", "ARS" => "$", "CLP" => "$", "COP" => "$",
      "MXN" => "$", "UYU" => "$U", "PYG" => "₲", "PEN" => "S/", "BOB" => "Bs", "CAD" => "CA$", "JPY" => "¥"
    }.freeze

    # ── i18n (v0.10) ──────────────────────────────────────────────────
    # Texto da gem: I18n.t("componentes_ui.<key>"). Quem chama passa sempre
    # default: com o texto pt-BR, para o app sem os YAML da gem continuar igual.
    #   ss_t("toast.undo", default: "Desfazer")
    def ss_t(key, **opts)
      I18n.t("componentes_ui.#{key}", **opts)
    rescue I18n::InvalidLocale
      # Fora do Rails (teste puro) o I18n pode não ter locale nenhum carregado.
      opts[:default].is_a?(String) ? I18n.interpolate(opts[:default], opts.except(:default, :locale)) : opts[:default]
    end

    # Idioma dos números e do dinheiro: ComponentesUi.config.locale ou o da página.
    def ss_number_locale
      (ComponentesUi.config.locale if ComponentesUi.respond_to?(:config)) || I18n.locale
    end

    # v1.38.0: texto de espera pelo verbo do botão ("Ler arquivo e conferir" → "Lendo…", "Gerar" → "Gerando…",
    # "Enviar link" → "Enviando…"). O gerúndio sai do 1º verbo do rótulo pela tabela componentes_ui.submitting_verbs
    # do idioma (lista "verbo|sinônimo=Gerúndio…", na mesma ordem nos três YAML); verbo fora da tabela, rótulo
    # vazio ou sem tabela cai no form.submitting ("Salvando…" / "Saving…" / "Guardando…"). Usado pelo f.ss_submit,
    # Ss::FormActionsComponent e Ss::ButtonComponent(submitting: true / busy: true).
    def ss_submitting_text(label = nil)
      fallback = ss_t("form.submitting", default: "Salvando…")
      word = label.to_s.strip[/\A[[:alpha:]]+/]&.downcase
      return fallback unless word

      Array(ss_t("submitting_verbs", default: "")).each do |pair|
        verbs, text = pair.to_s.split("=", 2)
        return text.strip if !text.to_s.strip.empty? && verbs.split("|").map(&:strip).include?(word)
      end
      fallback
    end

    # Moeda ISO dos helpers de dinheiro (padrão BRL).
    def ss_currency
      (ComponentesUi.config.currency if ComponentesUi.respond_to?(:config)) || "BRL"
    end

    def ss_currency_symbol(currency = nil)
      code = (currency || ss_currency).to_s.upcase
      CURRENCY_SYMBOLS.fetch(code, code)
    end

    # Idioma em BCP 47 para o Intl do navegador ("pt-BR", "en", "es").
    def ss_intl_locale = ss_number_locale.to_s.tr("_", "-")

    # Número no formato do idioma: ss_number(1234.5, precision: 2) → "1.234,50" (pt/es) ou "1,234.50" (en).
    def ss_number(value, precision: 0, locale: nil)
      loc = locale || ss_number_locale
      sep = ss_t("number.separator", locale: loc, default: ",")
      del = ss_t("number.delimiter", locale: loc, default: ".")
      v = value.to_f
      str = Kernel.format("%.#{precision.to_i}f", v.abs)
      int, dec = str.split(".")
      int = int.gsub(/(\d)(?=(\d{3})+\z)/, "\\1#{del}")
      neg = v.negative? && str.to_f != 0
      "#{"-" if neg}#{int}#{"#{sep}#{dec}" if dec}"
    end

    # v1.36.0: porcentagem com o valor já em pontos percentuais, sem espaço antes do %:
    #   ss_percent(12.5) → "12,5%" (pt/es) ou "12.5%" (en); ss_percent(0) → "0,0%"; ss_percent(nil) → "—".
    # sign: true põe "+" no positivo (variação); minus: o sinal do negativo ("-" ou o "−" tipográfico), como
    # no ss_money. Zero (também o que arredonda para zero) sai sem sinal.
    #   ss_percent(delta, precision: 0, sign: true, minus: "−") → "+12%", "−3%", "0%"
    def ss_percent(value, precision: 1, sign: false, locale: nil, minus: "-")
      return "—" if value.nil?

      v = value.to_f
      prec = precision.to_i
      text = ss_number(v.abs, precision: prec, locale:)
      rounded = v.round(prec)
      prefix = if rounded.negative? then minus
               elsif sign && rounded.positive? then "+"
               end
      "#{prefix}#{text}%"
    end

    # Espaço não separável (U+00A0) entre símbolo e número (v0.15.2): "R$" nunca fica
    # sozinho no fim da linha. O mesmo do SsFormats (Flutter) e do Intl (JS da gem).
    NBSP = "\u00A0"

    # Dinheiro no formato do idioma e na moeda da config (ou a de currency:, ISO 4217):
    #   ss_money(1234.5) → "R$ 1.234,50" (pt-BR), "R$1,234.50" (en), "1.234,50 R$" (es).
    #   ss_money(12, currency: "USD") → "US$ 12,00"; ss_money(10, currency: "CHF") → "CHF 10,00".
    # O espaço do formato sai não separável (U+00A0), também no "%u %n" de um YAML do app.
    # minus: o sinal do negativo ("-" ou o "−" tipográfico).
    def ss_money(value, currency: nil, precision: 2, locale: nil, minus: "-")
      loc = locale || ss_number_locale
      pattern = ss_t("money.format", locale: loc, default: "%u#{NBSP}%n").tr(" ", NBSP)
      v = value.to_f
      text = pattern.sub("%u", ss_currency_symbol(currency)).sub("%n", ss_number(v.abs, precision:, locale: loc))
      v.negative? && v.round(precision) != 0 ? "#{minus}#{text}" : text
    end

    # Quantidade sem zeros inúteis e com a unidade (v0.15.2, igual ao SsFormats.qty):
    #   ss_qty(2) → "2", ss_qty(1.5, "l") → "1,5 L" (litro em maiúscula), ss_qty(0.25, "kg") → "0,25 kg".
    def ss_qty(value, unit = nil, locale: nil)
      return "—" if value.nil?

      v = value.to_f
      n = if v == v.round
        v.round.to_s
      else
        sep = ss_t("number.separator", locale: locale || ss_number_locale, default: ",")
        Kernel.format("%.3f", v).sub(/0+\z/, "").tr(".", sep)
      end
      u = unit.to_s.strip
      return n if u.empty?

      "#{n} #{u == "l" ? "L" : u}"
    end

    # Data no formato curto do idioma (strftime dos YAML da gem):
    #   ss_date(d) → "31/10/2026" | ss_date(d, :day_month) → "31/10" | :day_month_time | :time
    def ss_date(value, format = :date)
      defaults = { date: "%d/%m/%Y", day_month: "%d/%m", day_month_time: "%d/%m %H:%M", time: "%H:%M" }
      value.strftime(ss_t("date.formats.#{format}", default: defaults.fetch(format)))
    end

    # Nomes de dia e mês do idioma (arrays dos YAML), 0 = domingo / 0 = janeiro.
    WEEKDAYS_PT = %w[dom seg ter qua qui sex sáb].freeze
    WEEKDAYS_LONG_PT = %w[domingo segunda-feira terça-feira quarta-feira quinta-feira sexta-feira sábado].freeze
    MONTHS_PT = %w[janeiro fevereiro março abril maio junho julho agosto setembro outubro novembro dezembro].freeze
    MONTHS_SHORT_PT = %w[jan fev mar abr mai jun jul ago set out nov dez].freeze

    # (default: com array no I18n é lista de alternativas, por isso o || depois.)
    def ss_weekdays(long: false) = ss_t("date.#{long ? "weekdays" : "weekdays_short"}", default: nil) || (long ? WEEKDAYS_LONG_PT : WEEKDAYS_PT)
    # v1.87.0 (issues#324): resumo curto do horário por dia da semana ("Seg–Sex 07:00–12:00, 14:00–18:00 · Sáb
    # 08:00–12:00"), par do SsWeeklyHours.summary. nil = horário não cadastrado (o produto diz o que mostrar).
    # A regra mora no Ss::WeeklyHoursComponent.summary.
    def ss_weekly_hours_summary(value, first_day: 1, labels: {}) = Ss::WeeklyHoursComponent.summary(value, first_day:, labels:)

    def ss_months(short: false) =ss_t("date.#{short ? "months_short" : "months"}", default: nil) || (short ? MONTHS_SHORT_PT : MONTHS_PT)

    # ── Moldura (v0.10.1) ─────────────────────────────────────────────
    # Script inline para o <head> do layout com Ss::AppShellComponent: lê a escolha
    # "menu recolhido" (localStorage ou cookie ss_shell_collapsed) e põe
    # data-ss-shell-collapsed no <html> antes da 1ª pintura (o menu não pisca aberto).
    # Também copia o localStorage antigo para o cookie, que o servidor lê.
    #   <head> … <%= ss_app_shell_head %> … </head>
    # Com CSP, sai com o nonce da requisição (content_security_policy_nonce).
    APP_SHELL_HEAD_JS = <<~JS.gsub(/\n\s*/, "").freeze
      (function(){try{var d=document.documentElement,v=null,m=document.cookie.match(/(?:^|;\\s*)ss_shell_collapsed=([01])/);
      try{v=localStorage.getItem("ss-shell-collapsed")}catch(e){}
      if(v!=="1"&&v!=="0")v=m?m[1]:null;
      if(v==="1")d.setAttribute("data-ss-shell-collapsed","");
      if(v&&(!m||m[1]!==v))document.cookie="ss_shell_collapsed="+v+"; path=/; max-age=31536000; samesite=lax"}catch(e){}})();
    JS

    def ss_app_shell_head
      nonce = (content_security_policy_nonce if respond_to?(:content_security_policy_nonce)) rescue nil
      attr = nonce ? %( nonce="#{ERB::Util.html_escape(nonce)}") : ""
      %(<script#{attr} data-ss-shell-head>#{APP_SHELL_HEAD_JS}</script>).html_safe
    end

    # v0.11: densidade. Nome válido ("compact"/"standard"/"comfortable"); o resto vira "standard".
    def ss_density(value = nil)
      v = (value || (ComponentesUi.config.density if ComponentesUi.respond_to?(:config))).to_s
      ComponentesUi::DENSITIES.include?(v) ? v : "standard"
    end

    # Atributo do <html> (ou de qualquer contêiner) com a densidade: vazio no padrão.
    #   <html lang="pt-BR" <%= tag.attributes(ss_density_attrs) %>>
    #   <section <%= tag.attributes(ss_density_attrs("compact")) %>>…</section>
    def ss_density_attrs(value = nil)
      d = ss_density(value)
      d == "standard" ? {} : { "data-ss-density" => d }
    end

    SS_DENSITY_HEAD_JS = <<~JS.gsub(/\s*\n\s*/, "").freeze
      (function(){try{var v=localStorage.getItem("ss-density");
      if(v==="compact"||v==="comfortable")document.documentElement.setAttribute("data-ss-density",v);
      else if(v==="standard")document.documentElement.removeAttribute("data-ss-density")}catch(e){}})();
    JS

    # v1.3: no <head>, antes do CSS: guarda a paleta do produto (o data-palette do <html>) em
    # data-palette-default e aplica o tema, a paleta e o OLED escolhidos (localStorage do
    # ss-theme) antes da 1ª pintura, sem piscar a cor padrão. "none" volta para a do produto.
    SS_THEME_HEAD_JS = <<~JS.gsub(/\s*\n\s*/, "").freeze
      (function(){try{var h=document.documentElement,d=h.dataset;
      if(d.palette&&d.paletteDefault===undefined)d.paletteDefault=d.palette;
      var t=localStorage.getItem("ss-theme");if(t==="light"||t==="dark")d.theme=t;else if(t==="none")delete d.theme;
      var p=localStorage.getItem("ss-palette");if(p==="none"){if(d.paletteDefault)d.palette=d.paletteDefault;else delete d.palette}
      else if(p)d.palette=p;
      var o=localStorage.getItem("ss-oled");if(o==="true")d.oled="";else if(o==="false")delete d.oled}catch(e){}})();
    JS

    def ss_theme_head
      nonce = (content_security_policy_nonce if respond_to?(:content_security_policy_nonce)) rescue nil
      attr = nonce ? %( nonce="#{ERB::Util.html_escape(nonce)}") : ""
      %(<script#{attr} data-ss-theme-head>#{SS_THEME_HEAD_JS}</script>).html_safe
    end

    # No <head>, antes do CSS: aplica a densidade que a pessoa escolheu (localStorage
    # ss-density, do Ss::DensityPickerComponent) antes da 1ª pintura e sobrevive ao morph
    # do Turbo. Sem escolha, vale a do <html> (ss_density_attrs / config).
    def ss_density_head
      nonce = (content_security_policy_nonce if respond_to?(:content_security_policy_nonce)) rescue nil
      attr = nonce ? %( nonce="#{ERB::Util.html_escape(nonce)}") : ""
      %(<script#{attr} data-ss-density-head>#{SS_DENSITY_HEAD_JS}</script>).html_safe
    end

    # v0.22: a fonte de exibição da suíte (Big Shoulders Display, 800 e 900), usada pelo título e pelos números
    # da tela de entrada (Ss::AuthLayoutComponent) e por --ss-font-display. Ponha no <head>, ao lado da Manrope:
    #   <%= ss_display_font_tag %>
    # preconnect: false quando o layout já faz o preconnect do Google Fonts.
    DISPLAY_FONT_URL = "https://fonts.googleapis.com/css2?family=Big+Shoulders+Display:wght@800;900&display=swap".freeze

    #
    # v0.28: self_hosted: true serve a Big Shoulders Display pelo próprio app (sem CDN), para a página
    # que só ela usa (tela de entrada). Fonte de uma página só vai no <head> pelo slot :ss_head:
    #   layout:  <head> … <%= ss_page_head %> </head>
    #   página:  <% content_for :ss_head, ss_display_font_tag(self_hosted: true) %>
    def ss_display_font_tag(preconnect: true, self_hosted: false)
      return stylesheet_link_tag("componentes_ui/fonts_display", "data-turbo-track": "reload") if self_hosted

      tags = []
      if preconnect
        tags << %(<link rel="preconnect" href="https://fonts.googleapis.com">)
        tags << %(<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>)
      end
      tags << %(<link rel="stylesheet" href="#{DISPLAY_FONT_URL}">)
      tags.join("\n").html_safe
    end

    # v0.27: as fontes da suíte (Manrope 400–800 e DM Mono 400/500) num helper só, para o <head>:
    #   <%= ss_font_tags %>                                  Google Fonts (o que os produtos já faziam à mão)
    #   <%= ss_font_tags(self_hosted: true) %>               servidas pelo próprio app, sem requisição externa
    #   <%= ss_font_tags(self_hosted: true, display: true) %> e a Big Shoulders Display (tela de entrada)
    # self_hosted: os woff2 vêm da gem (app/assets/fonts/componentes_ui, OFL 1.1) pelo Propshaft, com digest:
    # o stylesheet componentes_ui/fonts.css tem os @font-face e o Propshaft troca cada url() pelo caminho
    # com digest. A Manrope 400 e a 700 (texto e título) entram com <link rel="preload">, para o texto não
    # piscar na fonte do sistema. Funciona em intranet fechada e com CSP font-src 'self'.
    GOOGLE_FONTS_URL = "https://fonts.googleapis.com/css2?family=DM+Mono:wght@400;500&family=Manrope:wght@400;500;600;700;800&display=swap".freeze
    FONT_PRELOAD = %w[Manrope-Regular Manrope-Bold].freeze

    def ss_font_tags(self_hosted: false, display: false, preconnect: true, preload: true)
      tags = []
      if self_hosted
        if preload
          FONT_PRELOAD.each do |f|
            tags << %(<link rel="preload" href="#{ERB::Util.h(asset_path("componentes_ui/#{f}.woff2"))}" as="font" type="font/woff2" crossorigin>)
          end
        end
        tags << stylesheet_link_tag("componentes_ui/fonts", "data-turbo-track": "reload").to_s
        tags << stylesheet_link_tag("componentes_ui/fonts_display", "data-turbo-track": "reload").to_s if display
      else
        if preconnect
          tags << %(<link rel="preconnect" href="https://fonts.googleapis.com">)
          tags << %(<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>)
        end
        tags << %(<link rel="stylesheet" href="#{GOOGLE_FONTS_URL}">)
        tags << ss_display_font_tag(preconnect: false).to_s if display
      end
      tags.join("\n").html_safe
    end

    # v0.28: o que uma página pede para o <head> (content_for :ss_head): fonte extra, meta, preload.
    # O layout chama uma vez, no <head>; sem nada pedido, sai vazio.
    def ss_page_head = (content_for(:ss_head) if respond_to?(:content_for)).to_s.html_safe

    # v0.10.2: "Pular para o conteúdo" (.ss-skip), o primeiro Tab da página. Ponha logo no
    # começo do <body>; o alvo precisa de id (o <main> do AppShell é #conteudo, com tabindex=-1).
    #   <%= ss_skip_link %>   <%= ss_skip_link("#principal", "Ir para a lista") %>
    def ss_skip_link(target = "#conteudo", label = nil)
      label ||= ss_t("skip_link.label", default: "Pular para o conteúdo")
      %(<a href="#{ERB::Util.html_escape(target)}" class="ss-skip">#{ERB::Util.html_escape(label)}</a>).html_safe
    end

    # Cor da barra do navegador no celular (v0.19): <meta name="theme-color"> com a cor da marca da
    # suíte (o violeta padrão), para o produto não escrever hex no layout. color: troca (ex. a cor de
    # um cliente); dark: põe também a do tema escuro (o fundo da página no escuro).
    #   <%= ss_theme_color_tag %>
    THEME_COLOR = { light: "#5a45e8", dark: "#0e0d16" }.freeze

    def ss_theme_color_tag(color = nil, dark: false)
      c = color.to_s.match?(ComponentesUi::HEX) ? color.to_s : THEME_COLOR[:light]
      tags = [%(<meta name="theme-color" content="#{c}"#{' media="(prefers-color-scheme: light)"' if dark}>)]
      tags << %(<meta name="theme-color" content="#{THEME_COLOR[:dark]}" media="(prefers-color-scheme: dark)">) if dark
      tags.join("\n").html_safe
    end

    # Ícone da aba do navegador (v1.66): um único <link rel="icon">, para o produto não escrever a tag à
    # mão em cada layout. Sem href, o /icon.svg do public/ do produto. type: explícito vale; sem ele, a
    # extensão do caminho (sem a query) diz o tipo; extensão desconhecida (ex. a representação do Active
    # Storage) sai sem type, e o navegador fareja o arquivo.
    #   <%= ss_favicon_tag %>
    #   <%= ss_favicon_tag(tenant.logo_path, type: "image/png") %>
    FAVICON_TYPES = { ".svg" => "image/svg+xml", ".png" => "image/png", ".ico" => "image/x-icon" }.freeze

    def ss_favicon_tag(href = nil, type: nil)
      href = href.to_s.strip
      href = "/icon.svg" if href.empty?
      type = type.to_s.strip
      type = FAVICON_TYPES[File.extname(href.split(/[?#]/, 2).first.to_s).downcase].to_s if type.empty?
      attr_type = type.empty? ? "" : %( type="#{ERB::Util.html_escape(type)}")
      %(<link rel="icon" href="#{ERB::Util.html_escape(href)}"#{attr_type}>).html_safe
    end

    # Ícones do produto no <head> (v1.122.0), com os arquivos que o marca/icones/gerar põe no public/: o SVG da aba
    # (pelo ss_favicon_tag), o .ico dos navegadores sem SVG, o atalho do iPhone (180) e o manifest do PWA. Cada
    # caminho troca por argumento; nil ou "" tira aquela linha.
    #   <%= ss_app_icons_tag %>
    #   <%= ss_app_icons_tag(manifest: nil) %>
    def ss_app_icons_tag(icon: "/icon.svg", ico: "/favicon.ico", apple_touch: "/apple-touch-icon.png",
                         manifest: "/manifest.webmanifest")
      tem = ->(v) { !v.to_s.strip.empty? }
      esc = ->(v) { ERB::Util.html_escape(v.to_s.strip) }
      tags = []
      tags << ss_favicon_tag(icon) if tem.(icon)
      tags << %(<link rel="icon" href="#{esc.(ico)}" sizes="any">) if tem.(ico)
      tags << %(<link rel="apple-touch-icon" href="#{esc.(apple_touch)}" sizes="180x180">) if tem.(apple_touch)
      tags << %(<link rel="manifest" href="#{esc.(manifest)}">) if tem.(manifest)
      tags.join("\n").html_safe
    end

    # Nome da paleta e da família no idioma da página (paletas.rb tem o pt-BR, gerado).
    def ss_palette_name(slug)
      pt = ComponentesUi::PALETAS[slug.to_s] if defined?(ComponentesUi::PALETAS)
      ss_t("palettes.#{slug}", default: pt || slug.to_s)
    end

    def ss_palette_family(name)
      ss_t("palette_families.#{name.to_s.downcase.unicode_normalize(:nfkd).gsub(/[^a-z]/, "")}", default: name.to_s)
    end

    # "R$ 1.234,56" → R$ 1.234<small>,56</small> dentro de .ss-amount. Os centavos
    # saem pelo separador decimal do idioma ("$1,234.56" → <small>.56</small>), e o
    # símbolo depois do número também vale ("1.234,56 R$").
    #
    # v1.14.0: animate: true (par do SsAmount(animate:)) usa o Ss::OdometerComponent no lugar: o número rola ao
    # mudar (morph, turbo_stream ou JS no data-ss-odometer-text-value), com os mesmos centavos menores.
    def ss_amount(text, css: nil, animate: false)
      if animate && text.to_s.match?(/\d/)
        return render(Ss::OdometerComponent.new(text: text.to_s, size: "1em", css: ["ss-amount-odo", css].compact.join(" ")))
      end

      sep = Regexp.escape(ss_t("number.separator", locale: ss_number_locale, default: ","))
      main, cents, tail = text.to_s.match(/\A(.*?)(#{sep}\d{2})?(\s*[^\d\s][^\d]*)?\z/m).captures
      inner = cents ? "#{ERB::Util.h(main)}<small>#{ERB::Util.h(cents)}</small>#{ERB::Util.h(tail)}" : ERB::Util.h(text.to_s)
      %(<span class="#{["ss-amount", css].compact.join(" ")}">#{inner}</span>).html_safe
    end

    # ── v1.14.0: peça que aparece nas duas abas (par do SsTabHero) ─────
    # O view-transition-name para a mesma peça (o saldo, o avatar) nas duas abas da app_shell: na troca de aba
    # (AppShellComponent(tabs:, tab_transition: true) + ss_view_transitions_head) ela voa de um lugar ao outro.
    # O nome não pode aparecer duas vezes na mesma tela.
    #   <%= tag.div(ss_amount(saldo), class: "ss-figure", **ss_tab_hero("saldo")) %>
    def ss_tab_hero(name)
      slug = name.to_s.unicode_normalize(:nfkd).gsub(/\p{Mn}/, "").downcase.gsub(/[^a-z0-9_-]+/, "-").gsub(/-{2,}/, "-").delete_prefix("-").delete_suffix("-")
      { style: "view-transition-name: ss-tab-hero-#{slug}", data: { ss_tab_hero: slug } }
    end

    # ── v1.14.0: esqueleto no formato real (par do SsSkeleton.of) ──────
    # Renderiza o partial com dados de exemplo e troca, no HTML pronto, cada texto por um bloco do tamanho dele
    # (span .ss-skel-w, texto transparente sobre o --sk com o brilho do skeleton da v1.9) e cada imagem/svg/vídeo
    # por um bloco do mesmo tamanho; tira ids, href, action, name e eventos (nada clicável nem duplicado) e marca o
    # contêiner com aria-busy, aria-hidden no desenho e "Carregando…" para o leitor de tela.
    #   <%= turbo_frame_tag "pedidos", src: pedidos_path, loading: :lazy do %>
    #     <%= ss_skeleton_for("pedidos/linha", pedido: Pedido.new(numero: "0000", cliente: "Cliente exemplo")) %>
    #   <% end %>
    # count: repete o desenho (lista). O partial precisa render sem banco (os locals de exemplo são do produto).
    SKELETON_DROP = %w[id href action formaction name for src srcset onclick data-controller data-action data-turbo-frame].freeze
    def ss_skeleton_for(partial, count: 1, label: nil, css: nil, **locals)
      html = render(partial: partial, locals: locals).to_s
      frag = Nokogiri::HTML::DocumentFragment.parse(html)
      frag.css("img, svg, video, canvas, picture, iframe").each do |m|
        w = m["width"]
        h = m["height"]
        style = [("width:#{w.to_s.match?(/\A\d+\z/) ? "#{w}px" : w}" if w), ("height:#{h.to_s.match?(/\A\d+\z/) ? "#{h}px" : h}" if h)].compact.join(";")
        block = Nokogiri::XML::Node.new("span", frag.document)
        block["class"] = ["ss-skel-media", m["class"]].compact.join(" ")
        block["style"] = style if style.present?
        m.replace(block)
      end
      frag.css("input:not([type=hidden]), select, textarea, button").each { |f| f["tabindex"] = "-1"; f["disabled"] = "disabled" }
      frag.css("input[type=hidden], script, template").each(&:remove)
      texts = []
      frag.traverse { |n| texts << n if n.text? && n.content.strip.present? }
      texts.each do |n|
        span = Nokogiri::XML::Node.new("span", frag.document)
        span["class"] = "ss-skel-w"
        span.content = n.content.strip
        n.replace(span)
      end
      frag.traverse do |n|
        next unless n.element?

        SKELETON_DROP.each { |a| n.remove_attribute(a) }
        n.attribute_nodes.each { |a| n.remove_attribute(a.name) if a.name.start_with?("on") }
      end
      one = frag.to_html.html_safe
      label ||= ss_t("common.loading", default: "Carregando…")
      tag.div(class: ["ss-skel-of", css].compact.join(" "), "aria-busy": "true", role: "status", data: { ss_skeleton_for: partial.to_s }) do
        safe_join([tag.span(label, class: "ss-sr"), tag.div(safe_join(Array.new(count.to_i.clamp(1, 50)) { one }), class: "ss-skel-of-body", "aria-hidden": "true", inert: true)])
      end
    end

    # Minigráfico sem eixo (curva suave). Vai na base de um .ss-stat ou solto.
    # v0.16 (par do SsSparkline(target:, markMin:)): target: desenha a linha tracejada do alvo (entra
    # na escala); mark_min: true marca o menor valor com um ponto verde.
    def ss_sparkline(values, height: 44, area: true, target: nil, mark_min: false)
      vals = values.map(&:to_f)
      return "".html_safe if vals.size < 2

      w = 100.0
      top = 6.0
      h = height - top - 2
      lo, hi = (target ? vals + [target.to_f] : vals).minmax
      span = (hi - lo).zero? ? 1 : hi - lo
      pts = vals.each_with_index.map { |v, i| [w * i / (vals.size - 1), top + h * (1 - (v - lo) / span)] }
      d = +"M#{fmt(pts[0])}"
      pts.each_cons(2).with_index do |(p1, p2), i|
        p0 = pts[[i - 1, 0].max]
        p3 = pts[[i + 2, pts.size - 1].min]
        c1 = [p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6]
        c2 = [p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6]
        d << " C#{fmt(c1)} #{fmt(c2)} #{fmt(p2)}"
      end
      # v1.25: área em gradiente (24% da cor até transparente, como o _SparkPainter do Flutter). O id é único por
      # chamada: várias sparklines na mesma página (KpiStrip) não dividem o gradiente.
      gid = "ss-spark-g-#{SecureRandom.hex(5)}"
      area_path = if area
                    %(<defs><linearGradient id="#{gid}" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="0" y2="#{height}">) +
                      %(<stop offset="0" stop-color="currentColor" stop-opacity=".24"/><stop offset="1" stop-color="currentColor" stop-opacity="0"/>) +
                      %(</linearGradient></defs><path class="area" style="fill:url(##{gid})" d="#{d} L#{w},#{height} L0,#{height} Z"/>)
                  else
                    ""
                  end
      alvo = target ? %(<path class="target" d="M0,#{(top + h * (1 - (target.to_f - lo) / span)).round(2)} H#{w.to_i}"/>) : ""
      i = vals.index(vals.min)
      # Ponto do menor (não repete o último); a elipse compensa o preserveAspectRatio="none".
      minimo = mark_min && i != vals.size - 1 ? %(<ellipse class="min" cx="#{pts[i][0].round(2)}" cy="#{pts[i][1].round(2)}" rx="1.6" ry="3"/>) : ""
      # v1.25: ponto no último valor (halo + miolo, como no Flutter). Traço de comprimento zero com ponta redonda e
      # vector-effect: sai redondo mesmo com o preserveAspectRatio="none", e o `d` anima na troca de dados.
      fim = "M#{fmt(pts[-1])} h0"
      ponto = %(<path class="end-halo" d="#{fim}"/><path class="end" d="#{fim}"/>)
      (%(<svg class="ss-spark" viewBox="0 0 #{w.to_i} #{height}" preserveAspectRatio="none" aria-hidden="true">) +
        %(#{alvo}#{area_path}<path class="line" d="#{d}"/>#{minimo}#{ponto}</svg>)).html_safe
    end

    # Anéis concêntricos (até 3), valores de 0 a 1; center = texto do meio.
    def ss_rings(values, size: 128, stroke: 11, center: nil, colors: %w[var(--aurora-2) var(--aurora-3) var(--aurora-1)])
      circles = values.first(3).each_with_index.map do |v, i|
        r = size / 2.0 - stroke / 2.0 - i * (stroke + 4)
        pct = (v.to_f.clamp(0.0, 1.0) * 100).round(1)
        # stroke no style: atributo de apresentação do SVG não aceita var().
        attrs = %(cx="#{size / 2.0}" cy="#{size / 2.0}" r="#{r}" pathLength="100")
        %(<circle class="track" #{attrs} style="stroke:#{colors[i]}"/><circle class="fill" #{attrs} style="stroke:#{colors[i]};--v:#{pct};--i:#{i}"/>)
      end.join
      label = center ? %(<span>#{ERB::Util.h(center)}</span>) : ""
      %(<div class="ss-rings" style="width:#{size}px;height:#{size}px"><svg viewBox="0 0 #{size} #{size}" aria-hidden="true">#{circles}</svg>#{label}</div>).html_safe
    end

    # Iniciais sobre gradiente com matiz tirado do nome (sempre o mesmo).
    # status: "ok", "danger", "warn" (ponto no canto).
    # status: o ponto no canto ("success" ou qualquer valor = verde, "danger", "warn", "muted" = apagado,
    # v0.13); ring: true (v0.13) põe o anel na cor da marca (o ring: do SsAvatar).
    def ss_avatar(name, size: 42, status: nil, brand_hue: 250, ring: false)
      hue = (brand_hue + (ss_seed(name) % 5 - 2) * 24) % 360
      st = status ? %( data-status="#{ERB::Util.h(status)}") : ""
      st += " data-ring" if ring
      %(<span class="ss-avatar" style="--h:#{hue};--s:#{size}px" title="#{ERB::Util.h(name)}" aria-label="#{ERB::Util.h(name)}"#{st}>#{ERB::Util.h(ss_initials(name))}</span>).html_safe
    end

    # v0.19.2 (par do SsMonogram): sigla de loja, site ou companhia num quadrado arredondado (ou círculo,
    # circle: true) na cor de marca do terceiro, que é dado (#rrggbb validado; inválida = a cor da marca do
    # produto). label: o nome por extenso para o leitor de tela (padrão: a sigla). size: em px (20).
    #   <%= ss_monogram("ML", color: "#2D3277", label: "Mercado Livre") %>
    def ss_monogram(text, color: nil, size: 20, circle: false, label: nil)
      text = text.to_s
      vars = ["--s:#{size.to_i.clamp(8, 256)}px"]
      vars << "--ss-mono:#{color}" if color.to_s.match?(/\A#\h{6}\z/)
      vars << "--ss-mono-scale:#{text.length > 2 ? '.34' : (text.length == 2 ? '.42' : '.56')}"
      klass = ["ss-monogram", ("is-circle" if circle)].compact.join(" ")
      name = label.to_s.strip.empty? ? text : label.to_s
      %(<span class="#{klass}" style="#{vars.join(';')}" role="img" aria-label="#{ERB::Util.h(name)}">#{ERB::Util.h(text)}</span>).html_safe
    end

    # v0.13: as variáveis CSS da marca a partir de uma ou duas cores (#rrggbb), para pintar um
    # trecho (style=) com outra marca: o par do SsBrand.fromColors do Flutter (mesmas misturas:
    # hover = 14% de preto, suave = 14% sobre a superfície). Cor inválida = nil.
    #   <div style="<%= ss_brand_style("#0284c7", "#14b8a6") %>">…</div>
    def ss_brand_style(accent, accent2 = nil) = ComponentesUi.brand_css(accent, accent2)

    def ss_initials(name)
      parts = name.to_s.strip.split(/\s+/)
      return "?" if parts.empty?

      (parts.size == 1 ? parts[0][0] : parts[0][0] + parts[-1][0]).upcase
    end

    # Hash estável do nome (igual ao SsAvatar.seed do Flutter).
    def ss_seed(name)
      name.to_s.strip.downcase.encode("UTF-16LE").unpack("v*").reduce(7) { |h, u| (h * 31 + u) & 0x7fffffff }
    end

    # v0.5 ─────────────────────────────────────────────────────────────

    # Odômetro: cada dígito vira uma coluna 0–9 que rola até ele (o resto fica
    # como texto). Trocar o valor (morph do Turbo) faz os dígitos rolarem.
    def ss_odometer(text, css: nil)
      digits = text.to_s.scan(/\d|\D+/).map do |part|
        part.match?(/\d/) ? %(<span class="ss-odo-digit" style="--d:#{part}"><span>0123456789</span></span>) : "<span>#{ERB::Util.h(part)}</span>"
      end.join
      %(<span class="#{["ss-odometer", css].compact.join(" ")}"><span class="ss-sr">#{ERB::Util.h(text)}</span><span aria-hidden="true" style="display:contents">#{digits}</span></span>).html_safe
    end

    # Meia-lua com agulha: value de 0 a 1; text = número do meio (padrão: a porcentagem).
    def ss_gauge(value, label:, text: nil)
      v = value.to_f.clamp(0.0, 1.0)
      text ||= "#{(v * 100).round}%"
      %(<div class="ss-gauge" style="--v:#{v.round(3)}" role="img" aria-label="#{ERB::Util.h("#{label}: #{text}")}"><b>#{ERB::Util.h(text)}</b><small>#{ERB::Util.h(label)}</small></div>).html_safe
    end

    # v1.81.0 (issues#310): umidade do solo com planta, par do SsSoilMoisture. Vaso com terra, a água sobe até
    # value (0 a 1) e a planta fica viçosa (band: :ok), meio caída (:warn) ou murcha e amarelada (:dry);
    # :unknown (sem sinal) = planta neutra, sem água e "—". text = o número no vaso (padrão: a porcentagem);
    # label = a legenda de baixo (o nome do sensor); stale: true esmaece o desenho (dado velho).
    # O desenho (viewBox 120×120) é o mesmo do Flutter; ângulos e cores vêm do data-band no CSS (.ss-soil).
    SOIL_BANDS = %w[dry warn ok unknown].freeze

    def ss_soil_moisture(value, label:, text: nil, band: nil, stale: false)
      band = SOIL_BANDS.include?(band.to_s) ? band.to_s : "unknown"
      band = "unknown" if value.nil?
      v = band == "unknown" ? 0.0 : value.to_f.clamp(0.0, 1.0)
      text = "—" if band == "unknown"
      text ||= "#{(v * 100).round}%"
      defaults = { "dry" => "Seco", "warn" => "Atenção", "ok" => "Ok", "unknown" => "Sem sinal" }
      band_text = ss_t("soil.#{band}", default: defaults[band])
      aria = [ "#{label}: #{text}", (band_text unless band == "unknown"),
               (ss_t("soil.stale", default: "dado antigo") if stale) ].compact.join(", ")
      h = ->(s) { ERB::Util.h(s) }
      svg = format(SOIL_SVG, id: "ss-soil-#{SecureRandom.hex(4)}")
      (%(<div class="ss-soil" data-band="#{band}"#{' data-stale=""' if stale} style="--v:#{v.round(3)}" role="img" aria-label="#{h.(aria)}">) +
        %(<span class="ss-soil-art">#{svg}<b>#{h.(text)}</b></span>) +
        %(<span class="ss-soil-band"><span>#{h.(band_text)}</span></span><small>#{h.(label)}</small></div>)).html_safe
    end

    # O desenho da planta (%{id} = id único do recorte da água, um por peça na página; o mesmo do _SoilPainter do Flutter; coordenadas no viewBox 0 0 120 120).
    SOIL_SVG = <<~SVG.gsub(/\n\s*/, "").freeze
      <svg viewBox="0 0 120 120" aria-hidden="true" focusable="false">
        <defs><clipPath id="%{id}"><path d="M30 68H90L83 113Q82.5 115 80.5 115H39.5Q37.5 115 37 113Z"/></clipPath></defs>
        <path class="ss-soil-earth" d="M30 68H90L83 113Q82.5 115 80.5 115H39.5Q37.5 115 37 113Z"/>
        <g clip-path="url(#%{id})"><rect class="ss-soil-water" x="28" y="68" width="64" height="47"/></g>
        <path class="ss-soil-pot" d="M30 68H90L83 113Q82.5 115 80.5 115H39.5Q37.5 115 37 113Z"/>
        <rect class="ss-soil-rim" x="25" y="60" width="70" height="10" rx="3"/>
        <ellipse class="ss-soil-top" cx="60" cy="60" rx="30" ry="3.5"/>
        <g class="ss-soil-s1">
          <path class="ss-soil-stem" d="M60 60V42"/>
          <path class="ss-soil-leaf ss-soil-lr" d="M60 50Q70 42 80 50Q70 58 60 50Z"/>
          <path class="ss-soil-leaf ss-soil-ll" d="M60 50Q50 42 40 50Q50 58 60 50Z"/>
          <g class="ss-soil-s2">
            <path class="ss-soil-stem" d="M60 42V22"/>
            <path class="ss-soil-leaf ss-soil-tr" d="M60 22Q68 15 76 22Q68 29 60 22Z"/>
            <path class="ss-soil-leaf ss-soil-tl" d="M60 22Q52 15 44 22Q52 29 60 22Z"/>
          </g>
        </g>
      </svg>
    SVG

    # Anel em gomos: um gomo por unidade (até 60; acima disso, proporcional).
    # v0.16 (par do SsCountdownRing(warnAt:)): warn_at: n deixa o anel âmbar com n ou menos
    # (data-tone="warn") e vermelho no zero (data-tone="over").
    def ss_countdown(total:, left:, label: nil, warn_at: nil)
      total = [total.to_i, 1].max
      left = left.to_i.clamp(0, total)
      tone = if warn_at.nil? then nil elsif left.zero? then "over" elsif left <= warn_at.to_i then "warn" end
      n = [total, 60].min
      lit = total == n ? left : (left * n.to_f / total).round
      small = label ? %(<small>#{ERB::Util.h(label)}</small>) : ""
      aria = ERB::Util.h(ss_t("countdown.aria", default: "%{left} de %{total}", left: [left, label].compact.join(" "), total:))
      %(<div class="ss-countdown" style="--n:#{n};--left:#{lit}"#{%( data-tone="#{tone}") if tone} role="img" aria-label="#{aria}"><b>#{left}</b>#{small}</div>).html_safe
    end

    # Grade de constância: values_by_date = { Date|"aaaa-mm-dd" => número }.
    # Colunas = semanas (dom..sáb), a última termina hoje. Nível 0–4 pelo quartil
    # do valor entre os dias com valor (0 = nada; o maior = 4).
    def ss_heat(values_by_date, weeks: 12, today: Date.today, label: nil)
      label ||= ss_t("heat.label", default: "Constância")
      vals = values_by_date.to_h.each_with_object({}) { |(k, v), h| h[k.is_a?(Date) ? k : Date.parse(k.to_s)] = v.to_f }
      start = today - today.wday - (weeks - 1) * 7
      cells = (start..today).map do |d|
        v = vals[d].to_f
        %(<i data-level="#{ss_heat_level(v, vals.values)}" title="#{ss_date(d, :day_month)}: #{v % 1 == 0 ? v.to_i : v}"></i>)
      end.join
      %(<div class="ss-heat" role="img" aria-label="#{ERB::Util.h(label)}">#{cells}</div>).html_safe
    end

    # ── Ícones (v0.15) ────────────────────────────────────────────────
    # SVG inline do conjunto da gem (Heroicons v1, MIT; ComponentesUi::Icons), na cor do texto.
    # Aceita o nome da v1 e o da v2 ("magnifying-glass" → search); nome que não existe vira o
    # "question-mark-circle" (a tela nunca quebra por um ícone salvo no banco).
    #   ss_icon("credit-card")                      → .ss-icon (1,25rem)
    #   ss_icon("star", variant: :solid, size: :xs, css: "text-warn")
    #   ss_icon("bell", title: "Avisos")            → role="img" + <title>
    #   render Ss::NoteComponent.new(icon: "bell")  (v1.21.1: o nome basta; o componente dimensiona)
    # size: :xs (1rem), :sm (1,25rem, padrão), :md (1,5rem), :lg (1,75rem) ou nil (sem tamanho).
    ICON_SIZES = %i[xs sm md lg].freeze
    ICON_FALLBACK = "question-mark-circle".freeze

    def ss_icon_name(name)
      n = name.to_s.strip.downcase.delete_prefix("heroicon-").tr("_", "-")
      n = ComponentesUi::Icons::ALIASES.fetch(n, n)
      ComponentesUi::Icons::OUTLINE.key?(n) ? n : nil
    end

    def ss_icon?(name) = !ss_icon_name(name).nil?

    def ss_icon_names = ComponentesUi::Icons::OUTLINE.keys

    # v1.137.0 · a marca do herói (ui-design 4b) num elemento que já existe, par do SsHeroSlot:
    # tag.section(**ss_hero_attrs(class: "grid")) ou render Ss::KpiCardComponent.new(..., **ss_hero_attrs).
    # Mescla com o data: que vier; o teste da tela acha o herói por [data-ss-hero].
    def ss_hero_attrs(**attrs)
      attrs.merge(data: attrs[:data].to_h.merge(ss_hero: ""))
    end

    def ss_icon(name, variant: :outline, size: :sm, css: nil, title: nil)
      n = ss_icon_name(name) || ICON_FALLBACK
      solid = variant.to_s == "solid" && ComponentesUi::Icons::SOLID.key?(n)
      paint = solid ? %(viewBox="0 0 20 20" fill="currentColor") : %(viewBox="0 0 24 24" fill="none" stroke="currentColor")
      klass = ["ss-icon", ("is-#{size}" if ICON_SIZES.include?(size&.to_sym) && size.to_sym != :sm), (size.nil? ? "is-free" : nil), css].compact.join(" ")
      a11y = title.to_s.empty? ? %(aria-hidden="true") : %(role="img" aria-label="#{ERB::Util.h(title)}")
      body = (solid ? ComponentesUi::Icons::SOLID : ComponentesUi::Icons::OUTLINE).fetch(n)
      label = title.to_s.empty? ? "" : "<title>#{ERB::Util.h(title)}</title>"
      %(<svg xmlns="http://www.w3.org/2000/svg" #{paint} class="#{ERB::Util.h(klass)}" data-icon="#{n}" #{a11y} focusable="false">#{label}#{body}</svg>).html_safe
    end

    # ── Valor digitado como conta (v0.15) ─────────────────────────────
    # "45+12,50" → BigDecimal("57.5"); nil se não fecha. Ver ComponentesUi::AmountExpression.
    def ss_amount_expression(text) = ComponentesUi::AmountExpression.call(text)

    # Situação com pontinho: map = { "pago" => ["Pago", :success], … }.
    # Tons: neutral, info, success, warning, danger, accent. Fora do mapa: neutro.
    def ss_status(status, map)
      text, tone = map[status] || map[status.to_s] || map[status.to_s.to_sym] || [status.to_s, :neutral]
      # v0.18: :warn e :warning dão o mesmo âmbar (sai data-tone="warning", o de sempre).
      tone = :warning if tone.to_s == "warn"
      %(<span class="ss-status" data-tone="#{ERB::Util.h(tone)}">#{ERB::Util.h(text)}</span>).html_safe
    end

    # v0.21 · micro-animação de mudança de estado (par do SsCue): os data-* do Stimulus ss-cue
    # para pôr num elemento com a classe .ss-cue. kind: :on (ligou), :open (abriu), :arrive (chegou);
    # active: o estado agora; key: o mesmo objeto entre trocas do HTML (Turbo), para acenar só na
    # mudança de falso para verdadeiro. Junte o controller com o seu, se houver (controller: "x ss-cue").
    #   tag.div(class: "ss-cue", data: ss_cue_data(kind: :on, active: luz_ligada, key: "w1-luz")) { ... }
    CUE_KINDS = %w[on open arrive].freeze
    def ss_cue_data(kind:, active:, key: nil)
      k = CUE_KINDS.include?(kind.to_s) ? kind.to_s : "on"
      { controller: "ss-cue", ss_cue_kind_value: k, ss_cue_active_value: active ? "true" : "false", ss_cue_key_value: key&.to_s }.compact
    end

    # ── v1.11.0: a plataforma de quem abriu a página (par do SsPlatform do Flutter) ──────────────────
    # :ios (iPhone, iPad, inclusive o iPad que se diz Mac), :mac, :android ou :other, pelo User-Agent.
    # Serve para pôr o Ss::AppleButtonComponent primeiro para quem está num aparelho da Apple; o desenho das
    # peças web não muda por plataforma. Fora de uma requisição (teste, script): :other.
    #   ss_platform                       # => :ios
    #   ss_platform(user_agent: "…")      # o User-Agent dado
    def ss_platform(user_agent: nil)
      ua = user_agent || (request.user_agent if respond_to?(:request) && request)
      ua = ua.to_s
      return :ios if ua.match?(/iPhone|iPad|iPod/)
      return :android if ua.match?(/Android/)
      return :mac if ua.match?(/Macintosh|Mac OS X/)

      :other
    end

    # O aparelho é da Apple (iOS ou Mac)?
    def ss_apple_platform?(user_agent: nil) = %i[ios mac].include?(ss_platform(user_agent:))

    # ── v1.12.0 "Kit Brasil": os formatadores brasileiros (os mesmos SsFormats.cpf/cnpj/cep/phoneBr/boleto/nfeKey
    # do Flutter). O formato é o do Brasil em qualquer idioma; parcial quando incompleto. ──────────────────────
    def ss_cpf(text) = ComponentesUi::Br.format_cpf(text)
    def ss_cnpj(text) = ComponentesUi::Br.format_cnpj(text)
    def ss_document(text) = ComponentesUi::Br.format_document(text)
    def ss_cep(text) = ComponentesUi::Br.format_cep(text)
    def ss_phone_br(text) = ComponentesUi::Br.format_phone(text)
    def ss_boleto(text) = ComponentesUi::Br.format_boleto(text)
    def ss_nfe_key(text) = ComponentesUi::Br.format_nfe_key(text)

    # O QR Code de [text] em SVG (ComponentesUi::Qr, sem gem): <%= ss_qr_svg(pix, label: "QR Code do Pix") %>.
    def ss_qr_svg(text, label: nil, margin: 4, ecl: :m) = ComponentesUi::Qr.svg(text, label:, margin:, ecl:).html_safe

    # ── v1.13.0 "confiança na IA e suíte" ─────────────────────────────
    # O valor falado em centavos (par do SsSpeech.parseAmountPtBr): ss_spoken_amount("doze e meio") → 1250, ou nil.
    def ss_spoken_amount(text) = ComponentesUi::Speech.parse_amount(text)

    # O link do "Continuar no outro aparelho" com o estado da tela (par do SsHandoff.link):
    #   ss_handoff_link(request.url, { filtros: params[:f], rascunho: @rascunho }) → "…?s=eyJ…"
    def ss_handoff_link(base, state, param: "s") = ComponentesUi::Handoff.link(base, state, param:)

    # A hora curta das frases da v1.13: pt "18h"/"18h30", en "6 PM"/"6:30 PM", es "18:00".
    def ss_trust_clock(time)
      case I18n.locale.to_s[0, 2]
      when "en"
        h = time.hour % 12 == 0 ? 12 : time.hour % 12
        "#{time.min.zero? ? h : Kernel.format("%d:%02d", h, time.min)} #{time.hour < 12 ? "AM" : "PM"}"
      when "es" then Kernel.format("%d:%02d", time.hour, time.min)
      else time.min.zero? ? "#{time.hour}h" : Kernel.format("%dh%02d", time.hour, time.min)
      end
    end

    # O tempo relativo das peças da v1.13 ("há 3 dias", o mesmo timeAgo do Flutter); passa de uma semana, "dd/mm".
    def ss_trust_ago(time, now: Time.current)
      return nil if time.nil?

      secs = now - time.to_time
      mins = (secs / 60).floor
      return ss_t("trust.ago_now") if mins < 1
      return ss_t("trust.ago_minutes", n: mins) if mins < 60
      return ss_t("trust.ago_hours", n: mins / 60) if mins < 1440

      days = (secs / 86_400).floor
      return ss_t("trust.ago_yesterday") if days == 1
      return ss_t("trust.ago_days", n: days) if days < 7

      ss_date(time.to_time, :day_month)
    end

    # A frase do colar inteligente para o que o ComponentesUi::PasteDetector achou ("Isso parece um boleto de
    # R$ 123,45 com vencimento em 10/12/2026"), no idioma da página; os mesmos moldes do SsPasteDetector.summary.
    def ss_paste_summary(match)
      what = ss_t("br.paste_what.#{match.type}", default: "")
      return ss_t("br.paste_invalid", what:) if !match.valid && what.present?

      f = match.fields
      amount = f[:amount_cents] && ss_money(f[:amount_cents] / 100.0)
      date_s = f[:due_date] || f[:date]
      date = date_s && ss_date(Date.iso8601(date_s))
      key = case match.type
            when :pix then amount ? "pix" : "pix_free"
            when :boleto then if amount && date then "boleto"
                              elsif amount then "boleto_amount"
                              elsif date then "boleto_due"
                              else "boleto_plain"
                              end
            else match.type.to_s
            end
      vars = { amount: amount.to_s, date: date.to_s, name: f[:name].to_s, value: (f[:display] || match.value).to_s,
               model: (f[:model_name] || "NF-e").to_s, uf: f[:uf].to_s, number: (f[:number] ? ss_number(f[:number]) : ""),
               domain: f[:domain].to_s, count: (f[:length] || match.text.length).to_s }
      ComponentesUi::Br.fill(ss_t("br.paste_summary.#{key}", default: key), vars)
    end

    private

    def fmt(p) = "#{p[0].round(2)},#{p[1].round(2)}"

    def ss_heat_level(v, values)
      return 0 if v <= 0

      # Mesma conta do ssHeatLevel do Flutter: fração do maior valor, em 4 faixas.
      max = values.max.to_f
      return 0 if max <= 0

      (v / max * 4).ceil.clamp(1, 4)
    end
  end
end
