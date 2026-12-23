require "test_helper"

# v1.82.0 · **negrito** no text: da Ss::ChatComponent::Message (par do ssBoldSpans do Flutter), com escape de HTML antes
# da marcação, e o Ss::ChatActionComponent pendente sem botões. Origem: minhasuite/minha-eva#26.
class V1820WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  def bolha(text, **opts) = render_inline(Ss::ChatComponent::Message.new(from: :ai, text: text, **opts)).at_css(".ss-bubble").inner_html

  test "versão 1.110.0; seção no README, linha em Versões, catálogo e paridade" do
    assert_equal "1.110.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.82.0: **negrito** na bolha do chat do web"
    assert_includes readme, "- `v1.82.0` ("
    assert_includes readme, "ref: v1.110.0"
    assert_includes REPO.join("paridade.yml").read, "v1.82.0: sem par novo"
    assert_includes REPO.join("rails/catalogo/index.html").read, 'data-estado="negrito"'
  end

  test "**trecho** vira <strong>, com os parágrafos e as quebras de sempre" do
    assert_equal "<p>Você gastou <strong>R$ 10,00</strong> hoje.</p>", bolha("Você gastou **R$ 10,00** hoje.")
    assert_equal "<p><strong>a</strong><br>b <strong>c</strong></p><p>d <strong>e</strong></p>", bolha("**a**\nb **c**\n\nd **e**")
    assert_equal "<p>x <strong>a</strong><br><strong>b</strong> y</p>", bolha("x **a\nb** y")
  end

  test "** sem par: nada é formatado, como no Flutter" do
    assert_equal "<p>2 ** 3</p>", bolha("2 ** 3")
    assert_equal "<p>**a** e ** solto</p>", bolha("**a** e ** solto")
  end

  test "HTML no texto sai escapado, dentro e fora do negrito" do
    html = render_inline(Ss::ChatComponent::Message.new(from: :ai, text: "<img src=x onerror=alert(1)> **<script>alert(2)</script>**"))
    assert_empty html.css("img, script")
    assert_equal "<script>alert(2)</script>", html.at_css("strong").text
    assert_includes html.to_html, "&lt;img src=x onerror=alert(1)&gt;"
  end

  test "texto sem ** sai igual ao de antes" do
    ["oi", "a\nb\n\nc", "", "3 * 4 = 12", "a < b & c"].each do |t|
      antes = ApplicationController.helpers.then do |h|
        h.safe_join(t.split(/\n{2,}/).map { |p| h.tag.p(h.safe_join(p.split("\n"), h.tag.br)) })
      end
      assert_equal Nokogiri::HTML.fragment(antes).to_html, bolha(t)
    end
  end

  test "o assistente usa a mesma bolha" do
    render_inline(Ss::AssistantComponent.new(id: "eva", url: "/x", messages: [{ from: :ai, text: "Total: **R$ 5,00**" }]))
    assert_selector ".ss-bubble.is-ai strong", text: "R$ 5,00"
  end

  test "cartão pendente sem botão nenhum não deixa a faixa vazia; com URL, os botões de sempre" do
    render_inline(Ss::ChatActionComponent.new(title: "Despesa", description: "Confirme no app", expires_label: "Vale até amanhã"))
    assert_selector ".ss-chat-action.is-pending .ss-chat-action-expires", text: "Vale até amanhã"
    assert_no_selector ".ss-chat-action-btns, .ss-chat-action-result"
    render_inline(Ss::ChatActionComponent.new(title: "Despesa", confirm_url: "/c", cancel_url: "/x"))
    assert_selector ".ss-chat-action-btns form", count: 2
  end
end
