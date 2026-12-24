require "test_helper"

# v1.88.0 · o modo segurar do Ss::ConfirmDialogComponent (data-turbo-confirm-hold), par do showSsConfirm(hold: true):
# o diálogo traz o Ss::HoldToConfirmComponent escondido (alvo hold), o JS troca o OK por ele, e o confirm_hold: do
# ButtonComponent, SwitchComponent e DeviceTileComponent põe o atributo. Textos nos três idiomas. Origem:
# minhasuite/issues#364 (ponto crítico do Minha Automação).
class V1880WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers")

  test "versão 1.113.0; seção no README, linha em Versões, catálogo, paridade e CSS" do
    assert_equal "1.113.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.88.0: segurar para confirmar no diálogo de confirmação"
    assert_includes readme, "- `v1.88.0` ("
    assert_includes readme, "ref: v1.113.0"
    assert_includes REPO.join("paridade.yml").read, "v1.88.0: sem par novo"
    assert_includes REPO.join("rails/catalogo/index.html").read, 'data-estado="v1880-segurar"'
    assert_includes CSS.join("engine.css").read, '@import "./v1880_confirm_hold_web.css";'
    css = CSS.join("v1880_confirm_hold_web.css").read.gsub(%r{/\*.*?\*/}m, "")
    assert_empty css.scan(/#[0-9a-f]{3,8}\b|rgba?\(|hsla?\(/i)
  end

  test "o diálogo traz o segurar escondido, no tom da caixa, sem enviar o form do diálogo" do
    render_inline Ss::ConfirmDialogComponent.new(id: "confirmar", tone: :danger)
    assert_selector "dialog#confirmar button[value='ok']", text: "Confirmar"
    hold = page.find("dialog#confirmar .ss-dialog-actions button.ss-hold-confirm[data-ss-confirm-dialog-target='hold']", visible: :all)
    assert hold[:hidden]
    assert_equal "button", hold[:type]
    assert_includes hold[:class], "is-danger"
    assert_equal "Segure para confirmar", hold["data-ss-hold-confirm-label-value"]
    render_inline Ss::ConfirmDialogComponent.new(tone: :warn)
    assert_includes page.find("button.ss-hold-confirm", visible: :all)[:class], "is-danger"
    render_inline Ss::ConfirmDialogComponent.new
    refute_includes page.find("button.ss-hold-confirm", visible: :all)[:class], "is-danger"
  end

  test "rótulo padrão do segurar em pt, en e es" do
    { "pt-BR": "Segure para confirmar", en: "Hold to confirm", es: "Mantén pulsado para confirmar" }.each do |loc, texto|
      I18n.with_locale(loc) { render_inline Ss::ConfirmDialogComponent.new }
      assert_equal texto, page.find("button.ss-hold-confirm", visible: :all)["data-ss-hold-confirm-label-value"]
    end
  end

  test "JS: lê data-turbo-confirm-hold, troca o OK pelo segurar e fecha com ok quando enche" do
    js = JS.join("ss_confirm_dialog_controller.js").read
    assert_includes js, "d.turboConfirmHold"
    assert_includes js, '"ss-hold-confirm:confirm"'
    assert_match(/this\.okTarget\.hidden = this\.holding/, js)
    assert_match(/close\("ok"\)/, js)
    assert_includes js, 'tone !== "default"'
    assert_includes JS.join("ss_submit_confirm_controller.js").read, "hold: Boolean"
    assert_includes JS.join("ss_switch_controller.js").read, "confirmHold: Boolean"
  end

  test "ButtonComponent(confirm_hold: true): no form do button_to e fora do Turbo" do
    render_inline Ss::ButtonComponent.new(label: "Abrir", href: "/cmd", method: :post, confirm: "Abrir o portão?",
                                          confirm_button: "Segure para acionar", confirm_hold: true)
    assert_selector "form[data-turbo-confirm='Abrir o portão?'][data-turbo-confirm-hold='true'][data-turbo-confirm-button='Segure para acionar']"
    render_inline Ss::ButtonComponent.new(label: "Abrir", href: "/cmd", method: :post, confirm: "Abrir?", confirm_hold: true,
                                          form: { data: { turbo: false } })
    assert_selector "form[data-controller~='ss-submit-confirm'][data-ss-submit-confirm-hold-value='true']"
    render_inline Ss::ButtonComponent.new(label: "Excluir", href: "/x", method: :delete, confirm: "Excluir?")
    assert_no_selector "[data-turbo-confirm-hold]"
  end

  test "SwitchComponent e DeviceTileComponent(confirm_hold: true)" do
    render_inline Ss::SwitchComponent.new(label: "Sirene", url: "/cmd", confirm: "Ligar a sirene?", confirm_hold: true)
    assert_selector "form.ss-switch-form[data-turbo-confirm-hold='true']"
    render_inline Ss::SwitchComponent.new(label: "Sirene", name: "s", confirm: "Ligar?", confirm_hold: true)
    assert_selector "label[data-ss-switch-confirm-hold-value='true']"
    render_inline Ss::DeviceTileComponent.new(name: "Portão", action_url: "/cmd", confirm: "Acionar Portão?", confirm_hold: true)
    assert_selector "form.ss-device-press-form[data-turbo-confirm-hold='true']"
    render_inline Ss::DeviceTileComponent.new(name: "Fechadura", toggle_url: "/cmd", confirm: "Destrancar?", confirm_hold: true)
    assert_selector "form.ss-device-toggle-form[data-turbo-confirm-hold='true']"
    render_inline Ss::DeviceTileComponent.new(name: "Portão", action_url: "/cmd", confirm: "Acionar?", confirm_hold: "Segure para acionar", confirm_tone: :danger)
    assert_selector "form[data-turbo-confirm-hold='true'][data-turbo-confirm-button='Segure para acionar'][data-turbo-confirm-tone='danger']"
    render_inline Ss::SwitchComponent.new(label: "Sirene", url: "/cmd", confirm: "Ligar?", confirm_hold: "Segure para ligar", confirm_tone: :danger)
    assert_selector "form[data-turbo-confirm-hold='true'][data-turbo-confirm-button='Segure para ligar'][data-turbo-confirm-tone='danger']"
    render_inline Ss::DeviceTileComponent.new(name: "Portão", action_url: "/cmd", confirm_hold: true)
    assert_no_selector "[data-turbo-confirm-hold]"
    render_inline Ss::DeviceTileComponent.new(name: "Luz", action_url: "/cmd", confirm: "Acionar?")
    assert_no_selector "[data-turbo-confirm-hold]"
  end
end
