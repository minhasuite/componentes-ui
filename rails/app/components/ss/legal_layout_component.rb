module Ss
  # Miolo das páginas legais (v1.53.0, só web): privacidade, termos, exclusão de dados e as telas soltas que o app
  # abre no navegador (redefinir senha). A marca do produto na cor da paleta, o card com o texto longo
  # (Ss::ProseComponent) com o título e a data da última atualização, e o rodapé com os links legais e o contato.
  # Monta só o miolo do <body>: o <head> (tema, paleta, importmap, densidade, favicon) continua em cada produto.
  #
  #   <body class="ss-base ss-inputs min-h-screen" data-controller="ss-theme">
  #     <%= render(Ss::LegalLayoutComponent.new(product: "Minhas Vendas", title: content_for(:title),
  #                                             updated_on: @updated_on, contact_email: "contato@exemplo.com")) do %>
  #       <%= yield %>
  #     <% end %>
  #   </body>
  #
  # product: a marca no topo · title: o h1 do card · contact_email: o mailto do rodapé (nil tira o contato)
  # updated_on: Date/Time da "Última atualização: dd/mm/aaaa" (nil some) · links: [[rótulo, url], ...] do rodapé
  # (padrão Privacidade, Termos e Exclusão de dados em /privacidade, /termos e /exclusao).
  class LegalLayoutComponent < BaseComponent
    LINKS = [["Privacidade", "/privacidade"], ["Termos", "/termos"], ["Exclusão de dados", "/exclusao"]].freeze

    def initialize(product:, title:, contact_email: nil, updated_on: nil, links: LINKS, **rest)
      super(**rest)
      @product = product
      @title = title
      @contact_email = contact_email.presence
      @updated_on = updated_on
      @links = links || []
    end

    def call
      tag.div(**root_attrs(class: classes("ss-legal"))) do
        safe_join([tag.p(@product, class: "ss-legal-brand"), body, footer])
      end
    end

    private

    def body
      tag.main(class: "ss-card ss-card-pad") do
        render(Ss::ProseComponent.new(tag: :article)) do
          safe_join([tag.h1(@title), updated, content].compact)
        end
      end
    end

    def updated
      return unless @updated_on

      tag.p("#{ss_t('legal_layout.updated', default: 'Última atualização:')} #{ss_date(@updated_on)}",
            class: "ss-legal-updated")
    end

    def footer
      parts = @links.map { |label, href| link_to(label, href) }
      if @contact_email
        parts << safe_join([ss_t("legal_layout.contact", default: "contato:"), " ",
                            mail_to(@contact_email)])
      end
      tag.footer(safe_join(parts, " · "), class: "ss-legal-footer")
    end
  end
end
