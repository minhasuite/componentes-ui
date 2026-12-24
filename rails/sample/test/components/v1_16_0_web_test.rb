require "test_helper"

# v1.16.0 · Novidades depois de entrar (Ss::NewsDialogComponent ↔ showSsNewsDialog): o modal curto que o produto
# renderiza na primeira tela após o login. Até 3 itens, "Ver todas as novidades" e "Fechar".
class V1160WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  def items(n)
    Array.new(n) do |i|
      { id: "n#{i}", title: "Novidade #{i}", text: "Uma frase #{i}.", date: Date.new(2026, 11, 26 - i),
        image: "https://cdn.exemplo/#{i}.jpg", video_url: "https://cdn.exemplo/#{i}.mp4" }
    end
  end

  test "versão 1.115.0" do
    assert_equal "1.115.0", ComponentesUi::VERSION
    assert_includes REPO.join("README.md").read, "## v1.16.0"
  end

  test "abre sozinho, com título, capa, Ver vídeo, Ver todas e Fechar" do
    render_inline(Ss::NewsDialogComponent.new(id: "novidades", items: items(2), all_url: "https://site/novidades/"))
    assert_selector "dialog#novidades.ss-dialog-panel.ss-news-dialog[data-controller='ss-dialog'][data-ss-dialog-open-value='true']", visible: :all
    assert_selector "h2#novidades-title", text: "Novidades", visible: :all
    assert_selector "#novidades-sub", text: "O que mudou desde a sua última visita", visible: :all
    assert_selector "li.ss-news-item.has-cover", count: 2, visible: :all
    assert_selector "li[data-id='n0'] a.ss-news-cover[href='https://cdn.exemplo/0.mp4'][target=_blank][tabindex='-1'] img[src='https://cdn.exemplo/0.jpg'][alt='']", visible: :all
    assert_selector "li[data-id='n0'] time.ss-news-date[datetime='2026-11-26']", visible: :all
    assert_selector "li[data-id='n0'] h3.ss-news-title", text: "Novidade 0", visible: :all
    assert_selector "li[data-id='n0'] a.ss-news-watch[aria-label^='Ver vídeo: Novidade 0']", text: "Ver vídeo", visible: :all
    assert_selector ".ss-dialog-panel-foot a.ss-news-all[href='https://site/novidades/'][target=_blank]", text: "Ver todas as novidades", visible: :all
    assert_selector ".ss-dialog-panel-foot button.ss-news-close[data-action='ss-dialog#close']", text: "Fechar", visible: :all
    refute_selector ".ss-news-more", visible: :all
  end

  # v1.19.1: "Ver todas as novidades" (link) e "Fechar" (botão) com a mesma altura no rodapé.
  test "rodapé: link e botão com as mesmas classes de tamanho" do
    render_inline(Ss::NewsDialogComponent.new(items: items(1), all_url: "/n"))
    foot = page.find(".ss-dialog-panel-foot", visible: :all)
    all = foot.find("a.ss-news-all", visible: :all)[:class].split
    close = foot.find("button.ss-news-close", visible: :all)[:class].split
    size = ->(cls) { cls.grep(/\Ass-btn(-sm|-lg|-icon)?\z/).sort }
    assert_equal [ "ss-btn" ], size.(all)
    assert_equal size.(all), size.(close)
    refute_selector ".ss-dialog-panel-foot .ss-btn-sm", visible: :all
  end

  # v1.19.1: o diálogo aberto sozinho ao carregar não desenha o anel no [autofocus] até a primeira tecla (o anel por
  # fora deixava o "Fechar" 8 px mais alto que o "Ver todas"). A causa foi medida no navegador: os dois têm 40 px
  # (44 no toque); só o anel mudava a altura visível.
  test "foco inicial sem o anel até a primeira tecla" do
    render_inline(Ss::NewsDialogComponent.new(items: items(1), all_url: "/n"))
    assert_selector "dialog[data-ss-dialog-open-value='true'] button.ss-news-close[autofocus]", visible: :all
    gem = Pathname(ComponentesUi::Engine.root)
    css = gem.join("app/assets/tailwind/componentes_ui/v15_web.css").read
    assert_includes css, ".ss-dialog-panel[data-ss-quiet-focus] :focus-visible { outline-color: transparent; }"
    refute_match(/quiet-focus[^}]*!important/, css)
    js = gem.join("app/javascript/componentes_ui/controllers/ss_dialog_controller.js").read
    assert_includes js, "if (this.openValue) this.open({ quiet: true })"
    assert_includes js, %(document.addEventListener("keydown", this.onWake, true))
    assert_includes js, %(this.element.removeAttribute("data-ss-quiet-focus"))
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.19.1: botões do rodapé do diálogo com a mesma altura visível"
    assert_includes readme, "- `v1.19.1` ("
  end

  test "mais de 3: só os 3 primeiros e o aviso do resto" do
    render_inline(Ss::NewsDialogComponent.new(items: items(5), all_url: "/n", more: 1))
    assert_selector "li.ss-news-item", count: 3, visible: :all
    refute_selector "li[data-id='n3']", visible: :all
    assert_selector "p.ss-news-more", text: "E mais 3 novidades em Ver todas as novidades.", visible: :all
  end

  test "more: 1 no singular; sem capa nem vídeo" do
    render_inline(Ss::NewsDialogComponent.new(items: [ { id: "x", title: "Só texto" } ], more: 1))
    assert_selector "li.ss-news-item:not(.has-cover)", visible: :all
    refute_selector ".ss-news-cover, .ss-news-watch, .ss-news-all", visible: :all
    assert_selector "p.ss-news-more", text: "E mais 1 novidade em Ver todas as novidades.", visible: :all
  end

  test "sem itens não renderiza nada" do
    render_inline(Ss::NewsDialogComponent.new(items: [], all_url: "/n"))
    refute_selector "dialog", visible: :all
  end

  test "inglês" do
    I18n.with_locale(:en) { render_inline(Ss::NewsDialogComponent.new(items: items(1), all_url: "/n")) }
    assert_selector "h2", text: "What's new", visible: :all
    assert_selector ".ss-news-watch", text: "Watch video", visible: :all
    assert_selector ".ss-news-all", text: "See all updates", visible: :all
  end
end
