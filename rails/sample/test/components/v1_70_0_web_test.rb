require "test_helper"

# v1.70.0 · o voto "Útil / Não útil" num aviso da IA: Ss::FeedbackVoteComponent, par do SsFeedbackVote.
# Origem: minhasuite/meu-gestor#205.
class V1700WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")
  CSS = Pathname(ComponentesUi::Engine.root).join("app/assets/tailwind/componentes_ui")

  def voto(**opts) = Ss::FeedbackVoteComponent.new(url: "/avisos/7/voto", id: "fv", **opts)

  test "versão 1.112.0; seção no README, linha em Versões, catálogo, paridade e CSS" do
    assert_equal "1.112.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, '## v1.70.0: voto "Útil / Não útil" (SsFeedbackVote ↔ Ss::FeedbackVoteComponent)'
    assert_includes readme, "- `v1.70.0` ("
    assert_includes REPO.join("paridade.yml").read, 'SsFeedbackVote: "Ss::FeedbackVoteComponent"'
    cat = REPO.join("rails/catalogo/index.html").read
    assert_includes cat, 'data-comp="ss-feedback-vote"'
    %w[normal marcado enviando erro].each { |e| assert_match(/data-comp="ss-feedback-vote".*?data-estado="#{e}"/m, cat) }
    assert_includes CSS.join("engine.css").read, '@import "./v1700_feedback_vote_web.css";'
    assert_includes CSS.join("v1700_feedback_vote_web.css").read, ".ss-feedback-vote"
  end

  test "normal: um form POST para a url, dois botões de enviar com ícone e rótulo em texto, a pergunta do idioma" do
    render_inline(voto)
    assert_selector ".ss-feedback-vote[role=group][aria-label='Este aviso ajudou?']"
    assert_selector ".ss-feedback-vote-q", text: "Este aviso ajudou?"
    assert_selector "form.ss-feedback-vote-form[action='/avisos/7/voto'][method=post]"
    util = page.find("button.ss-feedback-vote-btn[value=util]")
    nao = page.find("button.ss-feedback-vote-btn[value=nao_util]")
    [util, nao].each do |b|
      assert_equal "submit", b["type"]
      assert_equal "value", b["name"]
      assert_equal "false", b["aria-pressed"]
      assert_equal "ss-busy", b["data-controller"]
      assert_equal "Enviando…", b["data-ss-busy-label-value"]
      refute b.disabled?
    end
    assert_selector "button[value=util] svg[data-icon='thumb-up'] + span", text: "Útil"
    assert_selector "button[value=nao_util] svg[data-icon='thumb-down'] + span", text: "Não útil"
    assert_no_selector ".ss-feedback-vote-error"
  end

  test "name: troca o campo; params: vira campo escondido; http_method: :patch" do
    render_inline(voto(name: "feedback[value]", params: { aviso_id: 7 }, http_method: :patch))
    assert_selector "button[name='feedback[value]'][value=util]"
    assert_selector "input[type=hidden][name=aviso_id][value='7']", visible: :all
    assert_selector "input[type=hidden][name=_method][value=patch]", visible: :all
  end

  test "marcado: aria-pressed, type=button sem name (tocar de novo não envia); o outro troca o voto" do
    render_inline(voto(value: "util"))
    util = page.find("button.ss-feedback-vote-btn", text: "Útil", exact_text: true)
    assert_equal "true", util["aria-pressed"]
    assert_equal "button", util["type"]
    assert_nil util["name"]
    assert_nil util["data-controller"]
    nao = page.find("button.ss-feedback-vote-btn[value=nao_util]")
    assert_equal "false", nao["aria-pressed"]
    assert_equal "submit", nao["type"]
    assert_selector "button[aria-pressed=true]", count: 1
  end

  test "value desconhecido é tratado como sem voto" do
    render_inline(voto(value: "talvez"))
    assert_no_selector "button[aria-pressed=true]"
  end

  test "enviando pelo servidor: aria-busy na raiz e no form, todos desligados, o tocado com o texto de espera" do
    render_inline(voto(value: "util", sending: "nao_util"))
    assert_selector ".ss-feedback-vote.is-sending[aria-busy=true] form.ss-feedback-vote-form[aria-busy=true]"
    assert_selector "button.ss-feedback-vote-btn[disabled]", count: 2
    assert_selector "button[value=nao_util][aria-busy=true] span", text: "Enviando…"
    assert_selector "button[aria-busy=true]", count: 1
  end

  test "erro: a mensagem com role=alert e Tentar de novo reenviando o retry_value" do
    render_inline(voto(value: "util", error: "Não deu para gravar o voto.", retry_value: "nao_util"))
    assert_selector ".ss-feedback-vote.is-error .ss-feedback-vote-error[role=alert]", text: "Não deu para gravar o voto."
    de_novo = page.find(".ss-feedback-vote-error button.ss-feedback-vote-retry")
    assert_equal "submit", de_novo["type"]
    assert_equal "value", de_novo["name"]
    assert_equal "nao_util", de_novo["value"]
    assert_equal "ss-busy", de_novo["data-controller"]
    assert_includes de_novo.text, "Tentar de novo"
    assert_selector "button.ss-feedback-vote-btn[aria-pressed=true]", text: "Útil", count: 1
  end

  test "error: true usa a mensagem do idioma; sem retry_value não há Tentar de novo" do
    render_inline(voto(error: true))
    assert_selector ".ss-feedback-vote-error", text: "Não deu para enviar seu voto."
    assert_no_selector ".ss-feedback-vote-retry"
  end

  test "disabled: true desliga os botões e o Tentar de novo; o marcado continua visível" do
    render_inline(voto(value: "nao_util", disabled: true, error: true, retry_value: "nao_util"))
    assert_selector "button.ss-feedback-vote-btn[disabled]", count: 2
    assert_selector "button.ss-feedback-vote-retry[disabled]"
    assert_selector "button[aria-pressed=true]", text: "Não útil"
  end

  test "rótulos e pergunta passados ganham; question: false tira a visível e fica no aria-label" do
    render_inline(voto(question: "A sugestão serviu?", useful_label: "Serviu", not_useful_label: "Não serviu"))
    assert_selector ".ss-feedback-vote-q", text: "A sugestão serviu?"
    assert_selector "button[value=util] span", text: "Serviu"
    assert_selector "button[value=nao_util] span", text: "Não serviu"
    render_inline(voto(question: false))
    assert_no_selector ".ss-feedback-vote-q"
    assert_selector ".ss-feedback-vote[aria-label='Este aviso ajudou?']"
  end

  test "textos em en e es" do
    { en: ["Was this notice helpful?", "Helpful", "Not helpful", "Couldn't send your vote.", "Try again", "Sending…"],
      es: ["¿Te ayudó este aviso?", "Útil", "No útil", "No se pudo enviar tu voto.", "Reintentar", "Enviando…"] }.each do |loc, (q, u, n, e, r, s)|
      I18n.with_locale(loc) do
        render_inline(voto(error: true, retry_value: "util"))
        assert_selector ".ss-feedback-vote-q", text: q
        assert_selector "button[value=util] span", text: u
        assert_selector "button[value=nao_util] span", text: n
        assert_selector ".ss-feedback-vote-error", text: e
        assert_selector ".ss-feedback-vote-retry", text: r
        assert_equal s, page.find("button[value=util]", match: :first)["data-ss-busy-label-value"]
      end
    end
  end

  test "CSS: tokens, foco visível, marcado, enviando e alvo de 44 px no celular" do
    css = CSS.join("v1700_feedback_vote_web.css").read
    refute_match(/#[0-9a-fA-F]{3,8}\b/, css.gsub(%r{/\*.*?\*/}m, ""), "cor só por token")
    assert_includes css, ".ss-feedback-vote-btn:focus-visible"
    assert_includes css, '.ss-feedback-vote-btn[aria-pressed="true"]'
    assert_includes css, '.ss-feedback-vote-btn[aria-busy="true"]'
    assert_includes css, "2.75rem"
  end
end
