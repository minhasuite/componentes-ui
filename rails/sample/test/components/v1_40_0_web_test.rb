require "test_helper"

# v1.40.0 · texto de espera pelo verbo do botão (ss_submitting_text no f.ss_submit, Ss::FormActionsComponent e
# Ss::ButtonComponent(submitting: true / busy: true)) e o aviso de erro de rede do Turbo (ss_net_controller.js, modelo
# no Ss::ToastStackComponent). Origem: minhasuite/issues#201.
class V1400WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  JS = REPO.join("rails/app/javascript/componentes_ui/controllers")

  def view = vc_test_controller.view_context

  test "versão 1.116.0; seção no README, linha em Versões, catálogo, script do catálogo e paridade" do
    assert_equal "1.118.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.40.0: espera pelo verbo do botão e aviso de erro de rede no Turbo"
    assert_includes readme, "- `v1.40.0` ("
    assert_includes readme, "O \"Salvando…\" padrão passou a seguir o verbo"
    assert_includes REPO.join("paridade.yml").read, "v1.40.0"
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, 'data-comp="ss-submit-wait"'
    assert_includes catalogo, 'data-estado="enviando"'
    assert_includes catalogo, 'data-estado="sem-conexao"'
    assert REPO.join("rails/sample/script/catalogo_v1400.rb").exist?
  end

  test "o gerúndio sai do 1º verbo do rótulo; fora da tabela, Salvando…" do
    I18n.with_locale(:"pt-BR") do
      assert_equal "Lendo…", view.ss_submitting_text("Ler arquivo e conferir")
      assert_equal "Gerando…", view.ss_submitting_text("Gerar")
      assert_equal "Gerando…", view.ss_submitting_text("Gerar código de convite")
      assert_equal "Enviando…", view.ss_submitting_text("Enviar link")
      assert_equal "Sugerindo…", view.ss_submitting_text("Sugerir com IA")
      assert_equal "Lançando…", view.ss_submitting_text("Lançar")
      assert_equal "Salvando…", view.ss_submitting_text("Salvar e criar outro")
      assert_equal "Salvando…", view.ss_submitting_text("Pedido novo")
      assert_equal "Salvando…", view.ss_submitting_text("")
      assert_equal "Salvando…", view.ss_submitting_text(nil)
    end
  end

  test "os três idiomas, com os pares em en e es" do
    I18n.with_locale(:en) do
      assert_equal "Reading…", view.ss_submitting_text("Read file")
      assert_equal "Generating…", view.ss_submitting_text("Generate")
      assert_equal "Sending…", view.ss_submitting_text("Send link")
      assert_equal "Saving…", view.ss_submitting_text("Order")
    end
    I18n.with_locale(:es) do
      assert_equal "Leyendo…", view.ss_submitting_text("Leer archivo")
      assert_equal "Generando…", view.ss_submitting_text("Generar")
      assert_equal "Enviando…", view.ss_submitting_text("Enviar enlace")
      assert_equal "Guardando…", view.ss_submitting_text("Pedido")
    end
  end

  test "a tabela tem o mesmo tamanho nos três idiomas e todo item é verbo=Gerúndio…" do
    lists = %w[pt-BR en es].map { |l| I18n.t("componentes_ui.submitting_verbs", locale: l) }
    assert_equal 1, lists.map(&:size).uniq.size
    lists.flatten.each { |item| assert_match(/\A[[:alpha:]|]+=[[:alpha:] ]+…\z/, item) }
  end

  test "f.ss_submit: espera pelo verbo; data explícito ganha" do
    html = view.ss_form_with(url: "/x") { |f| f.ss_submit("Ler arquivo e conferir") + f.ss_submit("Salvar") + f.ss_submit("Gerar", data: { turbo_submits_with: "Já vai…" }) }
    page = Capybara.string(html)
    assert page.has_css?("input[type=submit][value='Ler arquivo e conferir'][data-turbo-submits-with='Lendo…']")
    assert page.has_css?("input[type=submit][value='Salvar'][data-turbo-submits-with='Salvando…']")
    assert page.has_css?("input[type=submit][value='Gerar'][data-turbo-submits-with='Já vai…']")
  end

  test "Ss::FormActionsComponent: pelo verbo do submit:, explícito ganha, false tira" do
    render_inline(Ss::FormActionsComponent.new(submit: "Gerar", dialog: false))
    assert_selector "button[type=submit][data-turbo-submits-with='Gerando…']", text: "Gerar"
    render_inline(Ss::FormActionsComponent.new(dialog: false))
    assert_selector "button[type=submit][data-turbo-submits-with='Salvando…']", text: "Salvar"
    render_inline(Ss::FormActionsComponent.new(submit: "Enviar", submitting: "Mandando…", dialog: false))
    assert_selector "button[type=submit][data-turbo-submits-with='Mandando…']"
    render_inline(Ss::FormActionsComponent.new(submit: "Enviar", submitting: false, dialog: false))
    assert_no_selector "button[data-turbo-submits-with]"
  end

  test "Ss::ButtonComponent: submitting: true e busy: true pelo verbo; explícito ganha; false/nil sem espera" do
    render_inline(Ss::ButtonComponent.new(label: "Gerar", type: :submit, submitting: true))
    assert_equal "Gerando…", page.find("button")["data-turbo-submits-with"]
    render_inline(Ss::ButtonComponent.new(label: "Ler arquivo e conferir", type: :submit, busy: true))
    assert_equal "Lendo…", page.find("button")["data-ss-busy-label-value"]
    render_inline(Ss::ButtonComponent.new(label: "Conta nova", type: :submit, busy: true, submitting: true))
    assert_equal "Salvando…", page.find("button")["data-ss-busy-label-value"]
    assert_equal "Salvando…", page.find("button")["data-turbo-submits-with"]
    render_inline(Ss::ButtonComponent.new(label: "Sugerir", type: :submit, busy: "Pedindo à IA…", submitting: "Pedindo à IA…"))
    assert_equal "Pedindo à IA…", page.find("button")["data-ss-busy-label-value"]
    render_inline(Ss::ButtonComponent.new(label: "Gerar", type: :submit, submitting: false))
    assert_nil page.find("button")["data-turbo-submits-with"]
    render_inline(Ss::ButtonComponent.new(label: "Gerar", href: "/x", method: :post, submitting: true))
    assert_equal "Gerando…", page.find("button")["data-turbo-submits-with"]
    I18n.with_locale(:en) do
      render_inline(Ss::ButtonComponent.new(label: "Generate", type: :submit, busy: true))
      assert_equal "Generating…", page.find("button")["data-ss-busy-label-value"]
    end
  end

  test "a pilha de avisos leva o modelo do aviso de rede (textos do i18n); net: false tira" do
    render_inline(Ss::ToastStackComponent.new)
    assert_selector "#ss-toasts > template[data-ss-net-toast]", visible: :all
    inner = Capybara.string(rendered_content[%r{<template data-ss-net-toast="">(.*)</template>}m, 1].to_s)
    assert inner.has_css?(".ss-toast.is-bad[role=alert][data-ss-net][data-ss-toast-sticky-value=true]")
    assert inner.has_css?(".ss-toast-msg", text: "Sem conexão. Confira a internet.")
    assert inner.has_css?("button.ss-toast-action[type=button][data-ss-net-retry]", text: "Tentar de novo")
    assert inner.has_css?("button.ss-toast-close[data-action='ss-toast#close']")
    I18n.with_locale(:es) do
      render_inline(Ss::ToastStackComponent.new)
      assert_includes rendered_content, "Intentar de nuevo"
    end
    render_inline(Ss::ToastStackComponent.new(net: false))
    assert_no_selector "template[data-ss-net-toast]", visible: :all
  end

  test "JS: ouvinte global ligado pela gem, eventos tratados no lugar marcados e o ss-busy desfeito no erro" do
    net = JS.join("ss_net_controller.js").read
    assert_includes net, 'document.addEventListener("turbo:fetch-request-error", onError)'
    assert_includes net, "if (event.ssNetHandled || event.defaultPrevented) return"
    assert_includes net, "target.requestSubmit(by)"
    assert_includes JS.join("ss_logbook_controller.js").read, "e.ssNetHandled = true"
    assert_includes JS.join("ss_roster_controller.js").read, "e.ssNetHandled = true"
    assert_includes JS.join("ss_busy_controller.js").read, 'addEventListener("turbo:fetch-request-error", this.onShow)'
  end

  test "confirm: num button_to fora do Turbo liga o ss-submit-confirm no form; com Turbo, o data-turbo-confirm de sempre" do
    render_inline(Ss::ButtonComponent.new(label: "Gerar novo client_secret", href: "/apps/1/rotate", method: :patch, variant: :ghost,
                                          confirm: "O secret atual para de valer. Continuar?", confirm_tone: :danger,
                                          confirm_button: "Gerar novo", form: { data: { turbo: false } }))
    form = page.find("form[data-turbo=false]")
    assert_equal "ss-submit-confirm", form["data-controller"]
    assert_equal "O secret atual para de valer. Continuar?", form["data-ss-submit-confirm-message-value"]
    assert_equal "danger", form["data-ss-submit-confirm-tone-value"]
    assert_equal "Gerar novo", form["data-ss-submit-confirm-ok-value"]
    assert_nil form["data-turbo-confirm"]
    assert_nil form["onsubmit"]

    render_inline(Ss::ButtonComponent.new(label: "Remover", href: "/x/1", method: :delete, confirm: "Remover?", confirm_tone: :danger))
    form = page.find("form")
    assert_equal "Remover?", form["data-turbo-confirm"]
    assert_nil form["data-controller"]
  end

  test "CSS: o giro do botão ocupado fica no fluxo (o ::after do primário é o brilho absoluto)" do
    css = REPO.join("rails/app/assets/tailwind/componentes_ui/engine.css").read
    assert_includes css, '.ss-btn[aria-busy="true"]::after { position: static; inset: auto; transform: none; transition: none; background: none; }'
  end

  test "JS: ssToast exportado e o ss-submit-confirm com o window.confirm só de reserva" do
    toast = JS.join("ss_toast_controller.js").read
    assert_includes toast, "export function ssToast(message"
    sc = JS.join("ss_submit_confirm_controller.js").read
    assert_includes sc, "dialog?.ssConfirm ? await dialog.ssConfirm(this.messageValue, opts) : window.confirm(this.messageValue)"
  end

  test "comportamento no navegador (Playwright, Turbo e Stimulus) quando há os pacotes" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_net_check.mjs à mão (comando no arquivo)" unless node
    probe = "for (const m of ['playwright', '@hotwired/turbo/package.json', '@hotwired/stimulus/package.json']) require.resolve(m)"
    found = system(node, "-e", probe, out: File::NULL, err: File::NULL)
    skip "sem playwright/@hotwired: rode rails/sample/test/js/ss_net_check.mjs à mão (comando no arquivo)" unless found
    out = IO.popen([node, Rails.root.join("test/js/ss_net_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end
end
