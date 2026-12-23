require "test_helper"

# v1.90.0 · a pilha de avatares que abre em leque (.ss-avatars--fan + Stimulus ss-avatar-fan), par do
# SsAvatarStack(fan: true). Como a .ss-avatars não tem componente (é montada à mão), o teste lê o CSS e o JS do disco
# (como o v19_web_test) e garante que os cards que já usam a pilha não ganharam o leque. Origem: minhasuite/issues#338.
class V1900WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS_DIR = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")
  CSS = CSS_DIR.join("v1900_avatar_fan_web.css").read
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_avatar_fan_controller.js").read

  test "versão 1.105.0; seção no README, linha em Versões, catálogo, paridade e o CSS importado" do
    assert_equal "1.105.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.90.0: pilha de avatares que abre em leque"
    assert_includes readme, "- `v1.90.0` ("
    assert_includes readme, "ref: v1.105.0"
    assert_operator readme.index("## v1.90.0"), :<, readme.index("## v1.89.0")
    assert_includes REPO.join("paridade.yml").read, 'SsAvatarStack: ["css:.ss-avatars", "css:.ss-avatars--fan", "js:ss-avatar-fan"]'
    cat = REPO.join("rails/catalogo/index.html").read[/<section data-comp="ss-avatar".*?<\/section>/m]
    %w[leque-fechado leque-aberto leque-hover].each { |e| assert_includes cat, %(data-estado="#{e}") }
    assert_includes cat, 'class="ss-avatars ss-avatars--fan" data-controller="ss-avatar-fan" tabindex="0" role="group" aria-label='
    assert_includes cat, 'data-open="true"'
    assert_includes CSS_DIR.join("engine.css").read, '@import "./v1900_avatar_fan_web.css";'
  end

  test "CSS: abre com hover só em (hover: hover), com :focus-within e data-open, só por transform" do
    hover = CSS[/@media \(hover: hover\) \{(.*?)\n  \}/m, 1]
    assert hover, "a regra de hover precisa ficar dentro de @media (hover: hover)"
    assert_includes hover, ".ss-avatars--fan:hover"
    assert_includes hover, "> :hover { --ss-fan-y: calc(-1 * var(--ss-dist-small, 4px)); z-index: 1; }"
    # Fora da media query não há :hover (o toque ficaria preso nele).
    assert_not_includes CSS.gsub(%r{/\*.*?\*/}m, "").sub(hover, ""), ":hover"
    assert_includes CSS, ":focus-within:not([data-open=\"false\"])"
    assert_includes CSS, "[data-open]:not([data-open=\"false\"])"
    assert_includes CSS, ".ss-avatars--fan:focus-visible::before { display: block; top: 0; border-radius: 999px; outline: 2px solid var(--accent)"
    assert_includes CSS, "transform: translate("
    assert_includes CSS, "--ss-fan-x: calc(var(--i) * var(--ss-fan-step))"
    assert_includes CSS, ":dir(rtl) { --ss-fan-dir: -1; }"
    # Nada de margem, largura ou cor nova: a margem −8 da .ss-avatars não muda, o anel segue var(--page).
    assert_no_match(/margin|width:|#[0-9a-f]{3,6}\b/i, CSS.gsub(%r{/\*.*?\*/}m, ""))
  end

  test "CSS: reduzir movimento zera a transição no sistema e sob .ss-reduce-motion, mesmo sem .ss-base" do
    reduced = CSS[/@media \(prefers-reduced-motion: reduce\) \{(.*?)\n  \}/m, 1]
    assert_includes reduced, ".ss-avatars--fan > * { transition: none; }"
    assert_includes CSS, ":where(.ss-reduce-motion) .ss-avatars--fan > * { transition: none; }"
    assert_not_includes CSS, ".ss-base"
  end

  test "controller: toque abre e fecha, mouse não alterna, toque fora, Esc e foco saindo fecham, listener sai no disconnect" do
    %w[open() close() reset() tap(e) update()].each { |m| assert_includes JS, "  #{m.sub('()', '(')}" }
    assert_includes JS, %(if (e.pointerType === "mouse") return)
    # O toque no "+" (link ou botão dentro) não mexe no leque.
    assert_includes JS, %(e.target.closest("a, button"))
    assert_includes JS, %(this.element.dataset.open === "true" ? this.close() : this.open())
    assert_includes JS, %(e.key === "Escape")
    assert_includes JS, %(document.addEventListener("pointerdown", this.onOutside, true))
    assert_includes JS, %(document.removeEventListener("pointerdown", this.onOutside, true))
    assert_includes JS, %(if (!this.element.contains(e.target)) this.close())
    assert_includes JS, %(if (!this.element.contains(e.relatedTarget)) this.reset())
    assert_includes JS, 'setAttribute("aria-expanded"'
    disconnect = JS[/  disconnect\(\) \{(.*?)\n  \}/m, 1]
    %w[pointerup keydown focusout pointerleave].each { |ev| assert_includes disconnect, "removeEventListener(\"#{ev}\"" }
  end

  test "sem o leque ligado, nada muda: PersonCard e StatusTabCard seguem com a .ss-avatars de sempre" do
    render_inline(Ss::StatusTabCardComponent.new(status: "Concluída", tone: :success, title: "Web", people: %w[Ana Bia Caio Duda]))
    assert_selector ".ss-tabcard .ss-avatars .more", text: "+1"
    assert_no_selector ".ss-avatars--fan"
    assert_no_selector "[data-controller~='ss-avatar-fan']"
    render_inline(Ss::PersonCardComponent.new(name: "Ana Souza", team: %w[Bia Caio Duda Eva]))
    assert_selector ".ss-avatars"
    assert_no_selector ".ss-avatars--fan"
    assert_no_selector "[data-controller~='ss-avatar-fan']"
  end
end
