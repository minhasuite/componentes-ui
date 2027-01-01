// v1.139.0 o cartão da guia/boleto a pagar ([comV11390], minhasuite/meu-contador#3): o DAS do MEI em aberto com a
// composição, vencido, pago e expirado, e um boleto bancário com ação do app. Dados de exemplo com DV calculado (os
// mesmos do catálogo web).
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV11390(List<Componente> base) => [...base, _boleto];

Widget _pad(Widget w) => Padding(padding: const EdgeInsets.all(SsSpace.standard), child: w);

/// DAS do MEI de R$ 80,90 (48 dígitos de arrecadação, DV conferido).
const _das = '858700000006809003282028601201234560789012345675';
const _banco = '34191.09008 00012.345674 89012.345677 1 16560000012345';
final _venc = DateTime(2026, 2, 20);
const _rows = [SsBoletoRow(label: 'INSS', amountCents: 7590), SsBoletoRow(label: 'ISS', amountCents: 500)];

final _boleto = Componente(
  'ss-boleto-card',
  'SsBoletoCard',
  'Guia ou boleto a pagar (v1.139, par do Ss::BoletoCardComponent): valor grande, vencimento, composição com total, a linha digitável em blocos com "Copiar código" e o estado.',
  comportamentos: const [
    'Aceita a linha de 47 dígitos (boleto bancário), 48 (arrecadação: DAS, tributo, conta de consumo) ou o código de barras de 44, e mostra a linha formatada em blocos (SsBr.formatBoleto).',
    'A linha quebra entre os blocos, nunca no meio de um: cabe em 360 de largura sem rolagem lateral.',
    '"Copiar código" põe só os dígitos na área de transferência, vira "Copiado" por 2 s (o leitor de tela anuncia), dá o toque de seleção e chama onCopy.',
    'status: open (aviso), overdue (perigo), paid (sucesso) e expired (neutro) viram o selo com texto; statusLabel troca o texto. Pago e expirado tiram o copiar; o valor continua.',
    'rows: a composição (Principal, Multa, Juros...) com o total em destaque quando há amountCents; totalLabel troca o "Total".',
    'dueDate: "Vencimento dd/mm/aaaa"; dueLabel pronto ganha ("Pagar até 20/02/2026"). hint: \'\' tira a dica.',
    'actions: os botões do app (Pagar no banco, Gerar outra guia) no pé do cartão.',
  ],
  estados: [
    Estado(
      'das-em-aberto',
      'DAS do MEI em aberto, com a composição',
      (_) => _pad(
        SsBoletoCard(
          line: _das,
          amountCents: 8090,
          dueDate: _venc,
          title: 'DAS de janeiro/2026',
          subtitle: 'MEI · CNPJ 12.345.678/0001-95',
          rows: _rows,
          status: SsBoletoStatus.open,
        ),
      ),
      tamanho: const Size(360, 560),
    ),
    Estado(
      'vencido',
      'vencido, com multa e juros e o prazo pronto',
      (_) => _pad(
        const SsBoletoCard(
          line: _das,
          amountCents: 8090,
          dueLabel: 'Venceu em 20/12/2025 · pague até 31/01/2026',
          title: 'DAS de novembro/2025',
          rows: [
            SsBoletoRow(label: 'Principal', amountCents: 7590),
            SsBoletoRow(label: 'Multa', amountCents: 300),
            SsBoletoRow(label: 'Juros', amountCents: 200),
          ],
          status: SsBoletoStatus.overdue,
        ),
      ),
      tamanho: const Size(360, 580),
    ),
    Estado(
      'pago',
      'pago: o copiar sai, o valor fica',
      (_) => _pad(
        SsBoletoCard(
          line: _das,
          amountCents: 8090,
          dueDate: _venc,
          title: 'DAS de janeiro/2026',
          status: SsBoletoStatus.paid,
        ),
      ),
      tamanho: const Size(360, 260),
    ),
    Estado(
      'expirado',
      'expirado, com a ação do app',
      (_) => _pad(
        SsBoletoCard(
          line: _das,
          amountCents: 8090,
          dueDate: _venc,
          title: 'DAS de janeiro/2026',
          status: SsBoletoStatus.expired,
          actions: [SsButton(label: 'Gerar outra guia', icon: Icons.refresh_rounded, expand: false, onPressed: () {})],
        ),
      ),
      tamanho: const Size(360, 320),
    ),
    Estado(
      'boleto-bancario',
      'boleto bancário (47 dígitos) com ação',
      (_) => _pad(
        SsBoletoCard(
          line: _banco,
          amountCents: 12345,
          dueDate: DateTime(2026, 11, 27),
          title: 'Conta de luz',
          actions: [
            SsButton(
              label: 'Ver detalhes',
              variant: SsButtonVariant.ghost,
              expand: false,
              onPressed: () {},
            ),
          ],
        ),
      ),
      tamanho: const Size(360, 440),
    ),
  ],
);
