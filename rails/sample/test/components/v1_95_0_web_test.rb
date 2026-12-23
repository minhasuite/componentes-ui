require "test_helper"

# v1.95.0 · o esqueleto que se revela com varredura (ss-skeleton com reveal "sweep", o padrão, e a classe solta
# .ss-skel-reveal), par do SsSkeletonSwitch(reveal: SsSkeletonReveal.sweep). O comportamento (máscara no meio, fim limpo,
# clicável e selecionável, RTL, fade, navegação no frame, Reduzir movimento, Chromium e Firefox) roda no navegador pelo
# rails/sample/test/js/ss_skeleton_reveal_check.mjs. Origem: minhasuite/issues#348.
class V1950WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  JS = Pathname(ComponentesUi::Engine.root).join("app/javascript/componentes_ui/controllers/ss_skeleton_controller.js").read
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui/v19_movimento.css").read

  test "versão 1.106.0; seção no README, linha em Versões, catálogo, paridade e docs" do
    assert_equal "1.106.0", ComponentesUi::VERSION
    assert_includes REPO.join("flutter/pubspec.yaml").read, "version: 1.106.0"
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.95.0: esqueleto que se revela com varredura"
    assert_includes readme, "- `v1.95.0` ("
    assert_includes readme, "ref: v1.106.0"
    assert_operator readme.index("## v1.95.0"), :<, readme.index("## v1.94.0")
    assert_includes readme, 'ss_skeleton_reveal_value: "fade"'
    assert_includes REPO.join("paridade.yml").read, ".ss-skel-reveal"
    assert_includes REPO.join("docs/v19/movimento.md").read, "(v1.95.0)"
    cat = REPO.join("rails/catalogo/index.html").read[/<section data-comp="ss-skeleton-reveal".*?<\/section>/m]
    assert cat, "seção ss-skeleton-reveal no catálogo web"
    %w[esqueleto varrendo dado reduzido].each { |e| assert_includes cat, %(data-estado="#{e}") }
    assert_includes cat, "linear-gradient(to right, black"
  end

  test "o frame liga o ss-skeleton com a varredura como padrão e aceita o fade pelo data" do
    render_inline(Ss::SkeletonComponent.new(shape: :card, frame: { id: "c", src: "/c" }))
    frame = page.find("turbo-frame#c", visible: :all)
    assert_equal "ss-skeleton", frame["data-controller"]
    assert_nil frame["data-ss-skeleton-reveal-value"], "sem o data, o padrão do controller (sweep)"
    render_inline(Ss::SkeletonComponent.new(shape: :card, frame: { id: "f", src: "/f", data: { ss_skeleton_reveal_value: "fade" } }))
    assert_selector 'turbo-frame#f[data-controller="ss-skeleton"][data-ss-skeleton-reveal-value="fade"]', visible: :all
  end

  test "controller: value reveal, a classe pelo modo, a cópia com is-sweep, reduced() e o fim limpo" do
    assert_includes JS, 'reveal: { type: String, default: "sweep" }'
    assert_includes JS, 'const cls = this.revealValue === "fade" ? "ss-skel-in" : "ss-skel-reveal"'
    assert_includes JS, 'if (cls === "ss-skel-reveal") ghost.classList.add("is-sweep")'
    assert_match(/if \(!skel \|\| reduced\(\) \|\| document\.documentElement\.classList\.contains\("ss-reduce-motion"\)/, JS)
    assert_includes JS, 'ghost.setAttribute("aria-hidden", "true")'
    assert_includes JS, "if (e.target !== c) return; c.classList.remove(cls)"
    assert_includes JS, 'frame.classList.remove("is-ss-revealing")'
    assert_includes JS, "kids.forEach((c) => c.classList.remove(cls))"
    assert_includes JS, "setTimeout(done, 1000)"
  end

  test "CSS: máscara animada da esquerda para a direita, RTL ao contrário, sem máscara no fim e com Reduzir movimento" do
    assert_includes CSS, ".ss-skel-reveal { animation: ss-skel-reveal var(--ss-dur-medium) var(--ss-ease-enter) backwards; }"
    assert_includes CSS, '[dir="rtl"] .ss-skel-reveal, .ss-skel-reveal:dir(rtl) { animation-name: ss-skel-reveal-rtl; }'
    assert_includes CSS, "mask-image: linear-gradient(to right, black 40%, transparent 60%)"
    assert_includes CSS, "mask-image: linear-gradient(to left, black 40%, transparent 60%)"
    assert_includes CSS, ".ss-skel-ghost.is-sweep { animation: ss-skel-unveil var(--ss-dur-medium) var(--ss-ease-enter) forwards; }"
    # A máscara só existe nos keyframes: a regra da classe não tem mask-image (no fim não sobra).
    regra = CSS[/^\s*\.ss-skel-reveal \{[^}]*\}/]
    assert regra
    assert_no_match(/mask/, regra)
    reduz = CSS[/@media \(prefers-reduced-motion: reduce\) \{\s*\.ss-skel-reveal \{[^}]*\}\s*\}/m]
    assert reduz, "bloco prefers-reduced-motion da .ss-skel-reveal"
    assert_includes reduz, "animation: none"
    assert_includes reduz, "mask-image: none"
    assert_includes CSS, ":where(.ss-reduce-motion) .ss-skel-reveal { animation: none;"
    # .ss-skel-in segue o crossfade de antes.
    assert_includes CSS, ".ss-skel-in { animation: ss-skel-in var(--ss-dur-medium) var(--ss-ease-enter) both; }"
    refute_match(/#[0-9a-fA-F]{3,6}\b/, CSS, "cor só por token: a máscara é black/transparent")
  end

  test "comportamento no navegador (Playwright no Chromium e no Firefox, Turbo e Stimulus) quando há os pacotes" do
    node = ENV.fetch("PATH", "").split(":").map { File.join(_1, "node") }.find { File.executable?(_1) }
    skip "sem node no PATH: rode rails/sample/test/js/ss_skeleton_reveal_check.mjs à mão (comando no arquivo)" unless node
    probe = "for (const m of ['playwright', '@hotwired/turbo/package.json', '@hotwired/stimulus/package.json']) require.resolve(m)"
    found = system(node, "-e", probe, out: File::NULL, err: File::NULL)
    skip "sem playwright/@hotwired: rode rails/sample/test/js/ss_skeleton_reveal_check.mjs à mão (comando no arquivo)" unless found
    out = IO.popen([node, Rails.root.join("test/js/ss_skeleton_reveal_check.mjs").to_s], err: %i[child out], &:read)
    assert $?.success?, out
  end
end

# A vitrine: o cartão que se revela (varredura e crossfade lado a lado) e o recheio do frame com Recarregar.
class V1950VitrineTest < ActionDispatch::IntegrationTest
  test "a página mostra os dois frames do cartão com o esqueleto" do
    get "/vitrine/movimento_v190"
    assert_response :success
    assert_select 'turbo-frame#cartao-varre[data-controller="ss-skeleton"][src="/demo/cartao/cartao-varre"] .ss-skel.is-card'
    assert_select 'turbo-frame#cartao-varre[data-ss-skeleton-reveal-value]', count: 0
    assert_select 'turbo-frame#cartao-fade[data-ss-skeleton-reveal-value="fade"] .ss-skel.is-card'
  end

  test "o recheio traz o cartão e o Recarregar ligado ao ss-skeleton" do
    get "/demo/cartao/cartao-varre"
    assert_response :success
    assert_select "turbo-frame#cartao-varre article.ss-card h3", text: "Horta da varanda"
    assert_select 'turbo-frame#cartao-varre button[data-action="ss-skeleton#reload"]', text: "Recarregar"
    get "/demo/cartao/outro"
    assert_response :not_found
  end
end
