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

  test "versão 1.16.3" do
    assert_equal "1.16.3", ComponentesUi::VERSION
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
