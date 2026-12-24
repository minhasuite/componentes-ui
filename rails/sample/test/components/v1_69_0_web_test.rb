require "test_helper"

# v1.69.0 · ss_trust_clock pelo Kernel.format: dentro de um ViewComponent, `format` é o ViewComponent::Base#format (sem
# argumentos) e a hora com minutos quebrava o Ss::ApprovalCardComponent. Origem: meu-financeiro#167 (Caixa da Eva).
class V1690WebTest < ComponentTest
  REPO = Pathname(ComponentesUi::Engine.root).join("..")

  test "versão 1.116.0; seção no README e linha em Versões" do
    assert_equal "1.117.0", ComponentesUi::VERSION
    readme = REPO.join("README.md").read
    assert_includes readme, "## v1.69.0: hora com minutos dentro dos componentes (ss_trust_clock)"
    assert_includes readme, "- `v1.69.0` ("
  end

  test "pendente com validade e decidido com hora quebrada renderizam a hora com minutos" do
    now = Time.zone.local(2026, 12, 14, 9, 0)
    page = render_inline(Ss::ApprovalCardComponent.new(summary: "Marcar como pago", now: now,
                                                       expires_at: Time.zone.local(2026, 12, 16, 14, 35)))
    assert_includes page.text, "14h35"
    page = render_inline(Ss::ApprovalCardComponent.new(summary: "Marcar como pago", state: :approved, decided_by: "Olga",
                                                       decided_at: Time.zone.local(2026, 12, 14, 9, 7)))
    assert_includes page.text, "9h07"
  end

  test "en também" do
    at = Time.zone.local(2026, 12, 14, 18, 30)
    I18n.with_locale(:en) do
      page = render_inline(Ss::ApprovalCardComponent.new(summary: "x", state: :rejected, decided_by: "A", decided_at: at))
      assert_includes page.text, "6:30 PM"
    end
  end
end
