module Ss
  # v1.34.0 · página de erro do produto (404 e 500) com a marca, em pt-BR (en/es pelo locale), montada sobre o
  # Ss::EmptyStateComponent: :no_results no 404 e :error no 500 (role=alert). Não lê banco, sessão, tenant nem
  # usuário: serve ao exceptions_app do produto mesmo com o banco fora. Vai no layout "componentes_ui/error".
  #   render Ss::ErrorPageComponent.new(product: "Meu Gestor", status: 404, home_url: root_path, icon: "clipboard-document-check")
  # - status: 404 (página não encontrada) ou 500 (qualquer outro valor vira 500).
  # - home_url: destino de "Ir para o Painel" (anônimo: a tela que leva ao login, ex. /entrar).
  # - home_label: troca o rótulo da ação; icon: ícone (ss_icon) no quadrado da marca (sem ele, a inicial do produto).
  # Põe o título da aba (content_for :title) quando a página ainda não pôs (set_title: false não põe: vitrine, prévia).
  # id: troca o "conteudo" do <main> (alvo do ss_skip_link).
  class ErrorPageComponent < BaseComponent
    STATUSES = [404, 500].freeze

    def initialize(product:, status: 404, home_url: "/", home_label: nil, icon: nil, set_title: true, **opts)
      super(**opts)
      @product = product.to_s
      @status = status.to_i == 404 ? 404 : 500
      @home_url = home_url.presence || "/"
      @home_label = home_label
      @icon = icon
      @set_title = set_title
    end

    attr_reader :status

    def title = ss_t("error_page.title_#{@status}", default: @status == 404 ? "Página não encontrada" : "Algo deu errado do nosso lado")

    def text = ss_t("error_page.text_#{@status}", default: @status == 404 ? "O endereço não existe ou mudou." : "Já fomos avisados. Tente de novo em instantes.")

    def page_title = "#{title} — #{@product}"

    def before_render
      helpers.content_for(:title, page_title) if @set_title && !helpers.content_for?(:title)
    rescue StandardError
      nil
    end

    def call
      tag.main(**root_attrs(class: classes("ss-error-page"), id: @attrs.fetch(:id, "conteudo"), tabindex: "-1", data: { status: @status })) do
        safe_join([brand, panel])
      end
    end

    private

    def brand
      link_to(@home_url, class: "ss-error-brand") do
        safe_join([tag.span(mark, class: "ss-error-mark ss-grad", aria: { hidden: true }), tag.span(@product)])
      end
    end

    def mark
      return ss_icon(@icon, size: nil, css: "ss-error-mark-icon") if @icon && ss_icon?(@icon)

      @product.sub(/\A(meus?|minhas?)\s+/i, "")[0].to_s.upcase
    end

    def panel
      tag.div(class: "ss-error-panel") do
        safe_join([
          tag.p(ss_t("error_page.code", status: @status, default: "Erro %{status}"), class: "ss-error-code"),
          render(Ss::EmptyStateComponent.new(illustration: @status == 404 ? :no_results : :error, title:, text:,
                                             primary: { label: @home_label || ss_t("error_page.home", default: "Ir para o Painel"), url: @home_url }))
        ])
      end
    end
  end
end
