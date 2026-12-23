require "test_helper"

# v1.60.0 · Ss::CrudFormComponent: o formulário de cadastro em dois modos (modal global pelo turbo-frame ou página
# pela URL), o Ss::DialogComponent(mobile: :full) e o foco do ss-dialog. Origem: minhasuite/issues#203.
class V1600WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")

  test "versão 1.107.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.107.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.60.0: formulário de cadastro em dois modos (Ss::CrudFormComponent)"
    assert_includes readme, "- `v1.60.0` ("
    paridade = REPO.join("paridade.yml").read
    assert_includes paridade, "v1.60.0: Ss::CrudFormComponent, só web"
    assert_includes paridade, "  Ss::CrudFormComponent: "
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, 'data-comp="ss-crud-form"'
    assert_includes catalogo, 'data-estado="modal"'
    assert_includes catalogo, 'data-estado="pagina"'
  end

  test "modal: turbo-frame com o cabeçalho do diálogo, o X que fecha e o conteúdo" do
    render_inline(Ss::CrudFormComponent.new(title: "Nova tabela", subtitle: "Atacado e revenda", back: "/tabelas", modal: true)) do
      "<form id='f'></form>".html_safe
    end
    assert_selector "turbo-frame#modal > .ss-crud-form.is-modal.is-md[data-dialog-title='Nova tabela']"
    assert_selector ".ss-crud-form-head.ss-dialog-panel-head h2#modal-crud-title", text: "Nova tabela"
    assert_selector ".ss-crud-form-head .ss-dialog-panel-text p", text: "Atacado e revenda"
    assert_selector ".ss-crud-form-head button.ss-dialog-panel-x[data-ss-dialog-dismiss][aria-label='Fechar'][type=button]"
    assert_selector ".ss-crud-form-body form#f"
    refute_selector ".ss-page"
  end

  test "página: Ss::PageComponent com Voltar e o conteúdo num card" do
    render_inline(Ss::CrudFormComponent.new(title: "Editar Atacado", back: "/tabelas", modal: false, size: :lg)) { "<form id='f'></form>".html_safe }
    assert_selector ".ss-crud-form.is-page.is-lg .ss-page h1.ss-page-title", text: "Editar Atacado"
    assert_selector ".ss-page a.ss-page-back[href='/tabelas']", text: "Voltar"
    assert_selector ".ss-page-body .ss-card.ss-card-pad.ss-crud-form-card form#f"
    refute_selector "turbo-frame"
    render_inline(Ss::CrudFormComponent.new(title: "X", back: "/", modal: false, card: false)) { "<form id='g'></form>".html_safe }
    refute_selector ".ss-crud-form-card"
    assert_selector ".ss-page-body form#g"
  end

  test "o modo padrão vem do turbo-frame que pediu" do
    vc_test_request.headers["Turbo-Frame"] = "modal"
    render_inline(Ss::CrudFormComponent.new(title: "Nova", back: "/x")) { "ok" }
    assert_selector "turbo-frame#modal .ss-crud-form.is-modal"

    vc_test_request.headers["Turbo-Frame"] = "outro"
    render_inline(Ss::CrudFormComponent.new(title: "Nova", back: "/x")) { "ok" }
    assert_selector "turbo-frame#outro .ss-crud-form.is-modal"
  end

  test "sem frame, abre em página" do
    render_inline(Ss::CrudFormComponent.new(title: "Nova", back: "/x")) { "ok" }
    assert_selector ".ss-crud-form.is-page .ss-page"
  end

  test "rodapé do modal: Cancelar fecha, Salvar e criar outro só ao criar" do
    render_inline(Ss::CrudFormComponent.new(title: "Nova", back: "/x", modal: true)) { |c| c.actions(nil, save_and_new: true) }
    assert_selector ".ss-form-actions.is-sticky button.ss-btn-ghost[data-ss-dialog-dismiss]", text: "Cancelar"
    assert_selector ".ss-form-actions button[type=submit][name=save_and_new][value='1'][data-ss-dialog-keep-open].ss-btn-outline", text: "Salvar e criar outro"
    assert_selector ".ss-form-actions button[type=submit].ss-btn-primary", text: "Salvar"
    # ordem: Cancelar · Salvar e criar outro · Salvar
    assert_equal ["Cancelar", "Salvar e criar outro", "Salvar"], page.all(".ss-form-actions > *").map(&:text)

    render_inline(Ss::CrudFormComponent.new(title: "Editar", back: "/x", modal: true)) { |c| c.actions(nil, save_and_new: false) }
    refute_selector "[name=save_and_new]"
  end

  test "rodapé da página: Cancelar volta para back:, solto, e nunca Salvar e criar outro" do
    render_inline(Ss::CrudFormComponent.new(title: "Nova", back: "/tabelas", modal: false)) { |c| c.actions(nil, save_and_new: true, submit: "Criar") }
    assert_selector ".ss-form-actions:not(.is-sticky) a.ss-btn-ghost[href='/tabelas']", text: "Cancelar"
    refute_selector "[data-ss-dialog-dismiss]"
    refute_selector "[name=save_and_new]"
    assert_selector "button[type=submit]", text: "Criar"
  end

  test "aviso de salvo no modal (flash ou notice:), nunca na página" do
    render_inline(Ss::CrudFormComponent.new(title: "Nova", back: "/x", modal: true, notice: "Tabela criada.")) { "ok" }
    assert_selector ".ss-callout.ss-crud-form-notice[data-tone=success][role=status]", text: "Tabela criada."
    render_inline(Ss::CrudFormComponent.new(title: "Nova", back: "/x", modal: false, notice: "Tabela criada.")) { "ok" }
    refute_selector ".ss-crud-form-notice"
    vc_test_controller.flash[:notice] = "Do flash."
    render_inline(Ss::CrudFormComponent.new(title: "Nova", back: "/x", modal: true)) { "ok" }
    assert_selector ".ss-crud-form-notice", text: "Do flash."
  end

  test "Salvar e criar outro em en e es" do
    I18n.with_locale(:en) do
      render_inline(Ss::CrudFormComponent.new(title: "New", back: "/x", modal: true)) { |c| c.actions(nil, save_and_new: true) }
      assert_selector "[name=save_and_new]", text: "Save and add another"
    end
    I18n.with_locale(:es) do
      render_inline(Ss::CrudFormComponent.new(title: "Nueva", back: "/x", modal: true)) { |c| c.actions(nil, save_and_new: true) }
      assert_selector "[name=save_and_new]", text: "Guardar y crear otro"
    end
  end

  test "DialogComponent(mobile: :full)" do
    render_inline Ss::DialogComponent.new(id: "modal-dialog", title: "Formulário", global: true, header: false, mobile: :full)
    assert_selector "dialog#modal-dialog.ss-dialog-panel.is-headless.is-mobile-full", visible: :all
    render_inline Ss::DialogComponent.new(id: "d2", title: "x")
    refute_selector ".is-mobile-full", visible: :all
  end

  test "vazio: o botão do estado vazio (e o da tabela) abre no modal com data:" do
    render_inline Ss::EmptyStateComponent.new(title: "Nenhuma tabela", primary: { label: "Nova tabela", url: "/t/new", data: { turbo_frame: "modal" } })
    assert_selector "a.ss-btn-primary[href='/t/new'][data-turbo-frame=modal]", text: "Nova tabela"
    render_inline(Ss::DataTableComponent.new(rows: [], id: "t", caption: "Tabelas", empty: { title: "Nada", primary: { label: "Nova", url: "/n", data: { turbo_frame: "modal" } } })) { |t| t.column(:name, "Nome") }
    assert_selector "a.ss-btn-primary[href='/n'][data-turbo-frame=modal]", text: "Nova"
  end

  test "CSS: cabeçalho preso, esqueleto do frame vazio, tela cheia no celular e card da página" do
    assert_includes CSS.join("engine.css").read, '@import "./v1600_crud_web.css";'
    css = CSS.join("v1600_crud_web.css").read
    [".ss-crud-form.is-modal > .ss-crud-form-head { position: sticky; top: 0;",
     '.ss-dialog-panel[aria-busy="true"] .ss-dialog-panel-body > turbo-frame:empty::before',
     "dialog.ss-dialog-panel:is(.is-mobile-full, :has(.ss-crud-form.is-modal)) { height: 100dvh;",
     ".ss-crud-form.is-page .ss-crud-form-card { max-width: 32rem; }",
     ".ss-crud-form.is-page.is-lg .ss-crud-form-card { max-width: 44rem; }"].each { |k| assert_includes css, k }
  end

  test "ss-dialog: foco volta a quem abriu, vai ao 1º campo com erro e o nome acompanha a resposta" do
    js = JS.join("ss_dialog_controller.js").read
    ["this.pendingOpener = trigger", "back.focus({ preventScroll: true })", '[aria-invalid="true"]',
     "if (!this.hasTitleTarget) {"].each { |k| assert_includes js, k }
  end
end
