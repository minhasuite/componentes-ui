require "test_helper"

# v1.80.0 · o Ss::AssistantComponent numa caixa de altura limitada (painel lateral) rola a conversa por dentro e deixa
# o campo à vista: trilha de altura no .ss-assistant e coluna flex no .ss-assistant-main. Origem: meu-gestor#217.
class V1800WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")

  test "versão 1.111.0; seção no README, linha em Versões, paridade e CSS" do
    assert_equal "1.111.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.80.0: o assistente do web rola a conversa numa caixa de altura limitada"
    assert_includes readme, "- `v1.80.0` ("
    assert_includes readme, "ref: v1.111.0"
    assert_includes REPO.join("paridade.yml").read, "v1.80.0: sem par novo, só a altura limitada do Ss::AssistantComponent"
    assert_includes CSS.join("engine.css").read, '@import "./v1800_assistant_altura_web.css";'
  end

  test "o CSS dá a trilha de altura ao assistente sem conversas ao lado e deixa o painel do chat crescer" do
    css = CSS.join("v1800_assistant_altura_web.css").read.gsub(%r{/\*.*?\*/}m, "")
    assert_match(/\.ss-assistant:not\(\.has-side\)\s*\{\s*grid-template-rows:\s*minmax\(0,\s*1fr\);/, css)
    assert_match(/\.ss-assistant-main\s*\{[^}]*flex-direction:\s*column;[^}]*min-height:\s*0;/, css)
    assert_match(/\.ss-assistant-main\s*>\s*\.ss-chat-panel\s*\{\s*flex:\s*1 1 auto;/, css)
    refute_match(/#[0-9a-fA-F]{3,8}\b/, css, "sem cor")
  end

  test "o HTML segue o mesmo: o painel do chat é filho direto do .ss-assistant-main" do
    render_inline(Ss::AssistantComponent.new(id: "eva", url: "/perguntar", css: "flex-1 min-h-0",
                                             shortcuts: [{ label: "Vendas do mês" }]))
    assert_selector ".ss-assistant.flex-1.min-h-0 > .ss-assistant-main > section.ss-chat-panel > .ss-chat"
    assert_selector ".ss-assistant-main > section.ss-chat-panel form.ss-chat-form"
  end
end
