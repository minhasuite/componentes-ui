require "test_helper"

# v1.28.1 · Ss::NotificationCenterComponent no celular: o Silenciar (botão ou menu) e as respostas ficam dentro do cartão,
# e o menu do Silenciar aberto fica dentro da tela. Só CSS (v19_produto.css). Origem: minhasuite/issues#163.
class V1281WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = REPO.join("rails/app/assets/tailwind/componentes_ui/v19_produto.css").read
  AGORA = Time.utc(2026, 12, 7, 15)

  # O bloco @media (max-width: 560px) que vem depois do comentário da v1.28.1.
  def celular
    ini = CSS.index("@media (max-width: 560px) {", CSS.index("v1.28.1"))
    CSS[ini...CSS.index("\n  }", ini)]
  end

  def central(**item)
    render_inline(Ss::NotificationCenterComponent.new(id: "avisos", now: AGORA,
                                                      items: [{ id: 1, title: "Movimento na garagem", at: AGORA - 600, unread: true,
                                                                level: :critical, actions: [{ label: "Fechar", href: "/r" }, { label: "Ignorar", href: "/r" }],
                                                                **item }]))
  end

  test "versão 1.113.0; seção e linha em Versões no README" do
    assert_equal "1.113.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.28.1: Silenciar da central de avisos dentro do cartão no celular"
    assert_includes readme, "- `v1.28.1` ("
    assert_operator readme.index("## v1.28.1"), :<, readme.index("## v1.28.0")
  end

  test "celular: o extra e os botões ficam no cartão (quebram o rótulo em vez de esticar)" do
    css = celular
    assert_includes css, ".ss-ncenter-replies { min-width: 0; }"
    assert_match(/\.ss-ncenter-replies \.ss-btn, \.ss-ncenter-replies \.ss-ncenter-mute, \.ss-ncenter-replies \.ss-ncenter-mute > summary\.ss-menu-btn \{ max-width: 100%; min-width: 0; \}/, css)
    assert_match(/\.ss-ncenter-replies \.ss-btn, \.ss-ncenter-replies \.ss-ncenter-mute > summary\.ss-menu-btn \{[^}]*white-space: normal;/m, css)
  end

  test "celular: a lista do Silenciar abre presa às bordas do cartão, não a partir do botão" do
    css = celular
    assert_includes css, ".ss-ncenter-extra { position: relative; }"
    assert_includes css, ".ss-ncenter-replies .ss-ncenter-mute { position: static; }"
    assert_match(/\.ss-ncenter-replies \.ss-ncenter-mute > \.ss-ncenter-mute-list \{[^}]*left: calc\(var\(--ss-card-pad\) \* \.75\); right: calc\(var\(--ss-card-pad\) \* \.75\); min-width: 0;/m, css)
    # Sempre: a lista nunca passa da tela.
    assert_includes CSS, ".ss-ncenter-replies .ss-ncenter-mute > .ss-ncenter-mute-list { max-width: min(20rem, calc(100vw - 1rem)); }"
  end

  test "a regra nova é só da central: nenhum seletor solto de .ss-menu/.ss-menu-btn" do
    seletores = celular.lines.drop(1).filter_map { |l| l[/\A\s*([^{}\n]+)\{/, 1] }
    assert_operator seletores.size, :>=, 6
    seletores.flat_map { _1.split(",") }.map(&:strip).each do |s|
      assert s.start_with?(".ss-ncenter-"), "seletor fora da central: #{s}"
    end
  end

  test "Silenciar em botão (href): form com o botão ghost dentro das respostas" do
    central(mute: { href: "/avisos/1/silenciar", label: "Silenciar os avisos da cozinha" })
    assert_selector "li#avisos-item-1.has-extra .ss-ncenter-extra .ss-ncenter-replies form[action='/avisos/1/silenciar'] button.ss-btn-ghost",
                    text: "Silenciar os avisos da cozinha"
    assert_no_selector ".ss-ncenter-mute"
  end

  test "Silenciar em menu (options): details da central com a lista das opções" do
    central(mute: { options: [{ label: "Por 1 hora", href: "/avisos/1/silenciar?hours=1" },
                              { label: "Até amanhã às 8h da manhã", href: "/avisos/1/silenciar?hours=17" }] })
    menu = "li#avisos-item-1 .ss-ncenter-replies > details.ss-menu.ss-ncenter-mute"
    assert_selector "#{menu} > summary.ss-menu-btn", text: "Silenciar"
    assert_selector "#{menu} > .ss-ncenter-mute-list form[action='/avisos/1/silenciar?hours=17'] button", text: "Até amanhã às 8h da manhã", visible: :all
    assert_selector ".ss-ncenter-replies > *", count: 3
  end
end
