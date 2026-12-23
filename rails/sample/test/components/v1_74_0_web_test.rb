require "test_helper"

# v1.74.0 · Ss::LegalLayoutComponent: o miolo das páginas legais (marca, card com título, data e texto, rodapé com os
# links e o contato), copiado do layout legal do minhas-vendas. Só web. Origem: minhasuite/issues#184.
class V1740WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  GEM = Pathname(ComponentesUi::Engine.root)

  test "versão 1.108.0; seção no README, linha em Versões, catálogo, CSS e paridade" do
    assert_equal "1.108.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.74.0: layout das páginas legais (Ss::LegalLayoutComponent)"
    assert_includes readme, "- `v1.74.0` ("
    assert_includes REPO.join("paridade.yml").read, "Ss::LegalLayoutComponent:"
    catalogo = REPO.join("rails/catalogo/index.html").read
    assert_includes catalogo, 'data-comp="ss-legal-layout"'
    assert_includes catalogo, 'data-estado="sem-data"'
    assert_includes GEM.join("app/assets/tailwind/componentes_ui/engine.css").read, '@import "./v1740_legal_web.css";'
  end

  def legal(**opts)
    render_inline(Ss::LegalLayoutComponent.new(product: "Minhas Vendas", title: "Política de Privacidade",
                                               contact_email: "contato@exemplo.com", **opts)) do
      "<p>Texto da política.</p>".html_safe
    end
  end

  test "com data: marca, card com o prose, h1 uma vez, data dd/mm/aaaa, conteúdo e rodapé" do
    legal(updated_on: Date.new(2026, 12, 10))
    assert_selector "div.ss-legal > p.ss-legal-brand", text: "Minhas Vendas"
    assert_selector "div.ss-legal > main.ss-card.ss-card-pad > article.ss-prose"
    assert_selector "h1", count: 1, text: "Política de Privacidade"
    assert_selector "article.ss-prose > h1 + p.ss-legal-updated", text: "Última atualização: 10/12/2026"
    assert_selector "article.ss-prose p", text: "Texto da política."
    assert_selector "div.ss-legal > footer.ss-legal-footer a[href='/privacidade']", text: "Privacidade"
    assert_selector "footer a[href='/termos']", text: "Termos"
    assert_selector "footer a[href='/exclusao']", text: "Exclusão de dados"
    assert_selector "footer a[href='mailto:contato@exemplo.com']", text: "contato@exemplo.com"
    assert_includes page.find("footer").text, "Privacidade · Termos · Exclusão de dados · contato: contato@exemplo.com"
  end

  test "sem data: a linha de última atualização some" do
    legal
    assert_selector "h1", count: 1
    assert_no_selector ".ss-legal-updated"
    assert_no_text "Última atualização"
  end

  test "links: troca o rodapé; contact_email: nil tira o contato; css: e atributos vão na raiz" do
    render_inline(Ss::LegalLayoutComponent.new(product: "Meu Gestor", title: "Termos", links: [["Ajuda", "/ajuda"]],
                                               css: "extra", data: { x: "1" })) { "ok" }
    assert_selector "div.ss-legal.extra[data-x='1']"
    assert_selector "footer a[href='/ajuda']", text: "Ajuda"
    assert_no_selector "footer a[href='/privacidade']"
    assert_no_selector "footer a[href^='mailto:']"
    assert_no_text "contato:"
  end

  test "CSS: coluna de 48rem, marca na cor da paleta e rodapé apagado" do
    css = GEM.join("app/assets/tailwind/componentes_ui/v1740_legal_web.css").read
    assert_includes css, "max-width: 48rem"
    assert_match(/\.ss-legal-brand \{[^}]*color: var\(--accent\)/, css)
    assert_match(/\.ss-legal-footer \{[^}]*color: var\(--muted\)/, css)
    assert_includes css, "env(safe-area-inset-top"
  end
end
