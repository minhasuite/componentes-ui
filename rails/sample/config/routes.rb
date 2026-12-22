Rails.application.routes.draw do
  root "vitrine#show", pagina: "inicio"
  get "vitrine/:pagina" => "vitrine#show", as: :vitrine
  # Formulários de exemplo postam aqui (devolve o que veio, para ver o erro inline).
  post "vitrine/:pagina" => "vitrine#show"
  # v1.12.0: os endpoints de exemplo do Kit Brasil (o f.ss_cep e o f.ss_document chamam o do produto).
  get "demo/cep/:cep" => "vitrine#cep", as: :demo_cep
  get "demo/cnpj/:cnpj" => "vitrine#cnpj", as: :demo_cnpj
  # v1.13.0: a explicação da IA (Ss::ExplainComponent) e o rascunho que vai para o outro aparelho (Ss::ContinueOnComponent).
  post "demo/explicar" => "vitrine#explicar", as: :demo_explicar
  post "demo/continuar" => "vitrine#continuar", as: :demo_continuar
  # v1.34.0: a página de erro do produto (Ss::ErrorPageComponent) no layout componentes_ui/error, de tela cheia.
  get "erro/:status" => "vitrine#erro", as: :demo_erro, constraints: { status: /404|500/ }
  # v1.94.0: Duplicar e Excluir da lista que abre e fecha o espaço (Ss::AnimatedListComponent), por Turbo Stream de verdade.
  post "demo/lista/:id/duplicar" => "vitrine#lista_duplicar", as: :demo_lista_duplicar
  delete "demo/lista/:id" => "vitrine#lista_excluir", as: :demo_lista_excluir
  # v1.95.0: o recheio do frame do cartão que se revela com varredura (Ss::SkeletonComponent(frame:)), com uma espera
  # curta para o esqueleto aparecer; "Recarregar" (dentro do frame) volta ao esqueleto e busca de novo.
  get "demo/cartao/:frame" => "vitrine#cartao", as: :demo_cartao, constraints: { frame: /cartao-(varre|fade)/ }
  get "up" => "rails/health#show", as: :rails_health_check
end
