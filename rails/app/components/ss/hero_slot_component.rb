module Ss
  # v1.137.0 · a marca do herói da tela (ui-design 4b), par do SsHeroSlot (v1.123.0): não desenha nada
  # (display: contents), só põe data-ss-hero em volta do bloco principal para o teste da tela achar e conferir que
  # ele é o primeiro bloco depois do cabeçalho. Para marcar um elemento que já existe sem embrulhar, use os
  # atributos do helper ss_hero_attrs (data-ss-hero="").
  #
  #   <%= render(Ss::HeroSlotComponent.new) do %>
  #     <%= render Ss::KpiCardComponent.new(label: "Vendido no mês", ...) %>
  #   <% end %>
  #
  # tag: (padrão :div) troca o elemento (:section, :article).
  class HeroSlotComponent < BaseComponent
    def initialize(tag: :div, **rest)
      super(**rest)
      @tag = tag.to_s.presence_in(%w[div section article]) || "div"
    end

    def call
      content_tag(@tag, content, **root_attrs(class: classes("ss-hero-slot"), data: { ss_hero: "" }))
    end
  end
end
