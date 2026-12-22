module Ss
  # Lista que anima o item que entra ou sai por Turbo Stream (v1.94.0, par do SsAnimatedItem): embrulha os itens e
  # liga o controller ss-animated-list. append/prepend/before/after com o alvo nela fazem o item novo entrar abrindo
  # espaço; remove de um item dela faz ele sair encolhendo, com as linhas de baixo subindo. replace e update não
  # animam, nem o que já estava na página. Reduzir movimento: entra e sai na hora.
  #
  #   <%= render Ss::AnimatedListComponent.new(id: "itens", tag: :ul, css: "grid gap-2") do %>
  #     <% @itens.each do |i| %><li id="<%= dom_id(i) %>">…</li><% end %>
  #   <% end %>
  #
  #   # no controller
  #   render turbo_stream: turbo_stream.after(dom_id(original), partial: "itens/item", locals: { item: copia })
  #   render turbo_stream: turbo_stream.remove(dom_id(item))
  #
  # tag: :ul (padrão), :ol, :div ou :tbody (numa tabela, dentro do <table class="ss-table">; a linha encolhe pelo
  # conteúdo das células). Sem o componente, o mesmo vale com data-controller="ss-animated-list" no contêiner.
  # Remover com desfazer continua sendo o Ss::UndoableRemovalComponent (pode ficar dentro desta lista: o remove que
  # volta depois do commit tira o item já encolhido na hora).
  class AnimatedListComponent < BaseComponent
    TAGS = %i[ul ol div tbody].freeze

    def initialize(tag: :ul, **rest)
      super(**rest)
      @tag = tag.to_sym
      raise ArgumentError, "tag: precisa ser #{TAGS.join(', ')}" unless TAGS.include?(@tag)
    end

    def call
      # Controller do chamador (data: { controller: "x" }) soma com o da lista.
      outro = (@attrs[:data] || {}).to_h.transform_keys(&:to_sym)[:controller]
      content_tag(@tag, content, **root_attrs(class: classes("ss-animated-list"),
                                              data: { controller: [outro, "ss-animated-list"].compact.join(" ") }))
    end
  end
end
