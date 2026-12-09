module Ss
  # Arrastar e soltar arquivos: prévia de imagem, lista com tamanho e barra de progresso.
  # v1.38.0: arquivo fora do accept (arrastado ou escolhido em "Todos os arquivos") é recusado com aviso. O mesmo
  # markup vive no f.ss_file_field, com o rótulo, a ajuda e o erro do .ss-field.
  # Com direct_upload_url: (ex. rails_direct_uploads_url) o input leva data-direct-upload-url e o
  # Active Storage (activestorage.js) sobe ao enviar o form; a barra acompanha os eventos direct-upload:*.
  #   render Ss::FileDropComponent.new(name: "nota[anexos][]", label: "Anexos", accept: "image/*,.pdf",
  #     direct_upload_url: rails_direct_uploads_url)
  class FileDropComponent < BaseComponent
    attr_reader :name, :label, :hint, :accept, :multiple, :direct_upload_url, :id

    def initialize(name:, label: nil, hint: nil, accept: nil, multiple: true,
                   direct_upload_url: nil, id: nil, **rest)
      super(**rest)
      @name, @label, @hint, @accept, @multiple, @direct_upload_url = name, label, hint, accept, multiple, direct_upload_url
      @label ||= ss_t("file_drop.label", default: "Arquivos")
      @hint ||= ss_t("file_drop.hint", default: "Arraste aqui ou clique para escolher")
      @id = id || "ss-drop-#{SecureRandom.hex(3)}"
    end

    # v1.38.0: tipos em texto de gente ("Tipos: imagens, PDF"), o mesmo do f.ss_file_field.
    def types_text = ComponentesUi::FileTypes.text(accept)
  end
end
