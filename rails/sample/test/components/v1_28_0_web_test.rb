require "test_helper"

# v1.28.0 · Ss::ButtonComponent(busy:) (par do SsButton(loading:)): o botão de enviar fica ocupado e trava o form
# também fora do Turbo, pelo Stimulus ss-busy. Origem: minhasuite/issues#151.
class V1280WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  test "versão 1.28.0; seção no README, catálogo, paridade e o controller" do
    assert_equal "1.117.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.28.0: botão de enviar ocupado fora do Turbo"
    assert_includes readme, "- `v1.28.0` ("
    assert_includes REPO.join("rails/catalogo/index.html").read, 'data-estado="ocupado"'
    assert_includes REPO.join("paridade.yml").read, "v1.28.0"
    js = REPO.join("rails/app/javascript/componentes_ui/controllers/ss_busy_controller.js").read
    assert_includes js, 'setAttribute("aria-busy", "true")'
    assert_includes js, "event.submitter !== this.element"
    assert_includes REPO.join("rails/app/assets/tailwind/componentes_ui/engine.css").read, '.ss-btn[aria-busy="true"]::after'
  end

  test "busy: no botão de enviar liga o ss-busy com o texto de espera, sem perder o data do produto" do
    render_inline(Ss::ButtonComponent.new(label: "Sugerir com IA", type: :submit, name: "ai_suggest", value: "1", variant: :outline,
                                          busy: "Pedindo à IA…", data: { controller: "x", testid: "ia" }))
    btn = page.find("button[type='submit'].ss-btn-outline")
    assert_equal "x ss-busy", btn["data-controller"]
    assert_equal "Pedindo à IA…", btn["data-ss-busy-label-value"]
    assert_equal "ia", btn["data-testid"]
    assert_equal "ai_suggest", btn["name"]
    assert_equal "Sugerir com IA", btn.text.strip
  end

  test "busy: true trava com o texto pelo verbo (v1.40.0); sem busy:, igual à v1.27.1; em link ou botão comum, nada" do
    render_inline(Ss::ButtonComponent.new(label: "Enviar", type: :submit, busy: true))
    assert_equal "ss-busy", page.find("button")["data-controller"]
    assert_equal "Enviando…", page.find("button")["data-ss-busy-label-value"]

    render_inline(Ss::ButtonComponent.new(label: "Enviar", type: :submit, submitting: "Enviando…"))
    assert_nil page.find("button")["data-controller"]
    assert_equal "Enviando…", page.find("button")["data-turbo-submits-with"]

    render_inline(Ss::ButtonComponent.new(label: "Ler", busy: "Lendo…"))
    assert_nil page.find("button[type='button']")["data-controller"]
    render_inline(Ss::ButtonComponent.new(label: "Abrir", href: "/x", busy: "Abrindo…"))
    assert_nil page.find("a")["data-controller"]
  end
end
