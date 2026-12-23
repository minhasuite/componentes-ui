require "test_helper"

# v1.54.0 · Ss::ChatComponent(attach:, transport: :event): o clipe com files[] dentro do .ss-chat-form e o envio feito
# pelo produto (evento ss-chat:submit), repassados pelo Ss::AssistantComponent. Sem as opções, o chat é o de antes.
# Origem: minhasuite/issues#236 (a Eva igual no web do Financeiro, do Vendas e do Gestor, parte 2).
class V1540WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  DIR = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")
  ATTACH = { accept: "image/jpeg,image/png,image/webp,application/pdf", label: "Anexar foto ou PDF do cupom" }.freeze

  test "versão 1.109.0; seção no README, linha em Versões, catálogo, paridade, import e textos" do
    assert_equal "1.109.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.54.0: anexo e envio feito pelo produto no chat (Ss::ChatComponent(attach:, transport: :event))"
    assert_includes readme, "- `v1.54.0` ("
    assert_operator readme.index("## v1.54.0"), :<, readme.index("## v1.53.0: botão flutuante encaixado")
    assert_includes REPO.join("paridade.yml").read, "v1.54.0"
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, 'data-estado="anexo-evento"'
    assert_includes catalogo, 'data-estado="pensando-rotulo"'
    assert_includes DIR.join("engine.css").read, '@import "./v1540_chat_web.css";'
    %w[pt-BR en es].each do |l|
      yml = YAML.load_file(Pathname(ComponentesUi::Engine.root).join("config/locales/componentes_ui.#{l}.yml"))
      chat = yml.dig(l, "componentes_ui", "chat")
      assert chat["attach"].present? && chat["remove_file"].present?, "#{l}: chat.attach/remove_file"
    end
  end

  test "sem as opções novas o chat é o de antes: formulário só com url:, Turbo e sem clipe" do
    render_inline(Ss::ChatComponent.new(id: "c1", url: "/m"))
    assert_selector "section#c1[data-ss-chat-transport-value='turbo']"
    assert_selector "form.ss-chat-form[action='/m'][data-action='submit->ss-chat#sending turbo:submit-end->ss-chat#sent']:not([data-turbo])"
    assert_no_selector "input[type=file]"
    assert_no_selector ".ss-chat-file"
    assert_no_selector "form[enctype]"

    render_inline(Ss::ChatComponent.new(id: "c2"))
    assert_no_selector "form"
  end

  test "attach: põe o clipe com files[] dentro do form e a linha do anexo acima do campo" do
    render_inline(Ss::ChatComponent.new(id: "c3", url: "/m", attach: ATTACH))
    assert_selector "form.ss-chat-form[enctype='multipart/form-data'] .ss-field.ss-icon-btn.ss-file-btn label[for='c3-file'] .ss-sr",
                    text: "Anexar foto ou PDF do cupom"
    input = page.find("form.ss-chat-form input#c3-file", visible: :all)
    assert_equal "file", input["type"]
    assert_equal "files[]", input["name"]
    assert_equal ATTACH[:accept], input["accept"]
    assert_equal "change->ss-chat#picked", input["data-action"]
    assert_nil input["multiple"]
    assert_selector ".ss-chat-file[hidden][data-ss-chat-target='attachment'] button.ss-icon-btn[aria-label='Tirar o anexo'][data-action='ss-chat#unattach']",
                    visible: :all
    # a ordem na linha: clipe, campo, enviar
    html = page.native.to_html
    assert_operator html.index("c3-file"), :<, html.index("c3-input")

    render_inline(Ss::ChatComponent.new(id: "c4", url: "/m", attach: { multiple: true }, disabled: true))
    assert_selector "input#c4-file[multiple][disabled]", visible: :all
    assert_selector "label[for='c4-file'] .ss-sr", text: "Anexar arquivo"
  end

  test "transport: :event: o formulário existe sem url:, fora do Turbo e sem o sent do Turbo" do
    render_inline(Ss::ChatComponent.new(id: "c5", transport: :event))
    assert_selector "section#c5[data-ss-chat-transport-value='event']"
    form = page.find("form.ss-chat-form")
    assert_equal "false", form["data-turbo"]
    assert_equal "submit->ss-chat#sending", form["data-action"]
    assert_selector "textarea#c5-input.ss-chat-input"
    assert_selector "button.ss-chat-send[type=submit]"
  end

  test "AssistantComponent repassa attach: e transport:, os atalhos têm o form e a cota troca o texto de esgotada" do
    render_inline(Ss::AssistantComponent.new(id: "eva", transport: :event, attach: ATTACH, shortcuts: [{ label: "Saldo projetado" }],
                                             empty_title: "Olá, Ana!", quota: { used: 3, limit: 50, label: "Usos de IA este mês" }))
    assert_selector ".ss-assistant .ss-chat-empty .ss-assistant-empty-title", text: "Olá, Ana!"
    assert_selector ".ss-assistant-chips button.ss-chip[data-action='ss-assistant#pick']", text: "Saldo projetado"
    assert_selector ".ss-assistant form.ss-chat-form[data-turbo='false'] input[name='files[]']", visible: :all
    assert_selector ".ss-assistant-quota span", text: "Usos de IA este mês"

    render_inline(Ss::AssistantComponent.new(id: "eva", transport: :event, attach: ATTACH, placeholder: "Pergunte",
                                             quota: { used: 50, limit: 50, label: "Usos de IA este mês", exhausted: "Usos de IA do mês esgotados" }))
    assert_selector "textarea.ss-chat-input[disabled][placeholder='Usos de IA do mês esgotados']"
    assert_selector "input[name='files[]'][disabled]", visible: :all

    # Travado só por disabled: (IA desligada): o campo fica com o placeholder do produto.
    render_inline(Ss::AssistantComponent.new(id: "eva", transport: :event, placeholder: "Pergunte à Eva", disabled: true))
    assert_selector "textarea.ss-chat-input[disabled][placeholder='Pergunte à Eva']"
  end

  test "JS: o evento ss-chat:submit cancelável, o transport event e o anexo" do
    js = JS.join("ss_chat_controller.js").read
    assert_includes js, 'this.dispatch("submit", { detail: { text, files, form: this.formTarget }, cancelable: true })'
    assert_includes js, 'if (this.transportValue === "event") e.preventDefault()'
    assert_includes js, "if (!text && !files.length) { e.preventDefault(); return }"
    # só o vazio no log: fica no topo (a saudação não some no celular)
    assert_includes js, "if (this.onlyEmpty) { requestAnimationFrame(() => { el.scrollTop = 0 }); return }"
    css = DIR.join("v1540_chat_web.css").read
    assert_includes css, ".ss-thinking[data-label]::after { content: attr(data-label);"
    assert_includes css, ".ss-chat-file[hidden] { display: none; }"
  end

  test "comportamento no navegador (Playwright e Stimulus) quando há os pacotes" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_chat_event_check.mjs à mão (comando no arquivo)" unless node
    probe = "for (const m of ['playwright', '@hotwired/turbo/package.json', '@hotwired/stimulus/package.json']) require.resolve(m)"
    found = system(node, "-e", probe, out: File::NULL, err: File::NULL)
    skip "sem playwright/@hotwired: rode rails/sample/test/js/ss_chat_event_check.mjs à mão (comando no arquivo)" unless found
    out = IO.popen([node, Rails.root.join("test/js/ss_chat_event_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end
end
