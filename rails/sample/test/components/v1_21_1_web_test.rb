require "test_helper"

# v1.21.1 · Ss::NoteComponent aceita o nome do ícone (icon: "search"), como o ButtonComponent: desenha o ícone do
# ss_icon em vez de imprimir a palavra. SVG já seguro (ss_icon/icon dos produtos) sai igual. API igual.
# Origem: minhasuite/issues#102 (a palavra "search" saía ao lado de "Nenhuma empresa com ..." em /empresas).
class V1211WebTest < ComponentTest
  include ComponentesUi::Helpers

  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  def note(**opts) = render_inline(Ss::NoteComponent.new(text: "Nenhuma empresa com “xyz”.", **opts))

  test "versão 1.27.0, seção no README e estado no catálogo" do
    assert_equal "1.118.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.21.1: nome do ícone no Ss::NoteComponent"
    assert_includes readme, "- `v1.21.1` ("
    assert_includes readme, "ref: v1.118.0"
    assert_includes REPO.join("rails/catalogo/index.html").read, 'data-titulo="ícone pelo nome · icon: &quot;search&quot; (v1.21.1)"'
  end

  test "nome do ícone vira o SVG, sem a palavra solta" do
    note(icon: "search")
    assert_selector "p.ss-note > span.ss-note-ico[aria-hidden=true] > svg.ss-icon.is-free[data-icon=search]"
    assert_equal "Nenhuma empresa com “xyz”.", page.find("p.ss-note").text.strip
    refute_includes rendered_content, ">search<"
  end

  test "nome da v2 do Heroicons vale pelo alias" do
    note(icon: "magnifying-glass")
    assert_selector ".ss-note-ico svg[data-icon=search]"
    refute_includes page.find("p.ss-note").text, "magnifying-glass"
  end

  test "SVG já seguro passa como está, com o mesmo HTML de antes" do
    svg = ss_icon("bell", size: nil)
    render_inline(Ss::NoteComponent.new(text: "Sem avisos", icon: svg))
    # o que a v1.19.2 a v1.21.0 escreviam (@icon.to_s.html_safe), byte a byte
    antes = %(<p class="ss-note"><span class="ss-note-ico" aria-hidden="true">#{svg}</span><span>Sem avisos</span></p>)
    assert_equal antes, rendered_content.strip
    assert_selector ".ss-note-ico svg[data-icon=bell]", count: 1
  end

  test "nome desconhecido vira o question-mark-circle, nunca texto" do
    note(icon: "nao-existe")
    assert_selector ".ss-note-ico svg[data-icon=question-mark-circle]"
    refute_includes page.find("p.ss-note").text, "nao-existe"
  end

  test "String com SVG não marcada como segura é tratada como nome" do
    note(icon: +'<svg data-x="1"></svg>')
    assert_selector ".ss-note-ico svg[data-icon=question-mark-circle]"
    refute_selector "svg[data-x]"
  end

  test "sem icon: não há .ss-note-ico" do
    note
    refute_selector ".ss-note-ico"
    note(icon: "")
    refute_selector ".ss-note-ico"
  end
end
