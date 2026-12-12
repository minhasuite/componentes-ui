// v1.56.0 dinheiro com sinal e no texto ([comV1560], minhasuite/issues#252): o SsAmount.signed (o MoneyText do
// Financeiro) e o SsMoneyText (o MoneyText do Gestor), com o modo privacidade.
import 'package:componentes_ui/componentes_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogo.dart';

List<Componente> comV1560(List<Componente> base) => [...base, _signed, _moneyText];

Widget _pad(Widget w) => Padding(padding: const EdgeInsets.all(20), child: w);

Widget _linhas(List<Widget> ws) => _pad(
  Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [for (final w in ws) Padding(padding: const EdgeInsets.only(bottom: 10), child: w)],
  ),
);

final _signed = Componente(
  'ss-amount-signed',
  'SsAmount.signed',
  'Valor com sinal (v1.56.0): recebe centavos e escreve o sinal além da cor do sentido, para não depender só dela. '
      'Entrada "+R\$ 1.234,56" em verde, saída "-R\$ 89,90" em vermelho, zero sem sinal e apagado. neutral (saldo, '
      'limite) tira o "+" e o verde. Os estáticos signedText/signedColor dão só a string ou a cor (value: e '
      'valueColor: do SsListRow). No web, o ss_amount com o sinal na string.',
  comportamentos: const [
    'Valor em centavos; formato do SsFormats.of (ou formats: SsFormats.forCurrency("USD")).',
    'Positivo: "+" e successText; negativo: "-" e dangerText; zero: sem sinal e muted.',
    'neutral: sem "+" e em ink; só o negativo fica em dangerText.',
    'color: fixa manda (ex.: sobre o SsAuroraCard), também no modo privacidade.',
    'SsPrivacyScope escondido: "R\$ •••" sem sinal e em ink (a cor entregaria entrada ou saída); o leitor diz '
        '"valor oculto".',
  ],
  estados: [
    Estado(
      'sentidos',
      'positivo, negativo e zero',
      (_) => _linhas(const [
        SsAmount.signed(123456, size: 20),
        SsAmount.signed(-8990, size: 20),
        SsAmount.signed(0, size: 20),
      ]),
      tamanho: const Size(360, 150),
    ),
    Estado(
      'neutral',
      'saldo positivo e negativo (neutral) e outra moeda',
      (_) => _linhas([
        const SsAmount.signed(250000, size: 20, neutral: true),
        const SsAmount.signed(-4500, size: 20, neutral: true),
        SsAmount.signed(1200, size: 20, formats: SsFormats.forCurrency('USD')),
      ]),
      tamanho: const Size(360, 150),
    ),
    Estado(
      'oculto',
      'modo privacidade: sem sinal nem cor',
      (_) => SsPrivacyScope(
        hidden: true,
        child: _linhas(const [
          SsAmount.signed(123456, size: 20),
          SsAmount.signed(-8990, size: 20),
          SsAmount.signed(0, size: 20),
        ]),
      ),
      tamanho: const Size(360, 150),
    ),
  ],
);

final _moneyText = Componente(
  'ss-money-text',
  'SsMoneyText',
  'Texto corrido com dinheiro (v1.56.0): cada valor sai em DM Mono no tamanho e na cor do texto, e o espaço depois '
      'do símbolo vira não separável. Reconhece o formato do SsFormats.of (real por padrão). No web, o ss_money '
      'dentro do texto.',
  comportamentos: const [
    'Casa "R\$ 1.234,56", "R\$1,00" e "-R\$ 12,00" (com o real); outra moeda pelo SsFormatsScope.',
    'Estilo do valor: o do texto (tamanho, cor, altura), em DM Mono, peso padrão w500.',
    'SsPrivacyScope escondido: cada valor vira "R\$ •••" e o texto em volta fica igual.',
  ],
  estados: [
    Estado(
      'padrao',
      'frase com dois valores',
      (_) => _pad(
        const SsMoneyText(
          r'Aprovar a compra de R$ 12.480,90 do fornecedor (limite de R$ 10.000,00 por pedido).',
          style: TextStyle(fontSize: 14),
        ),
      ),
      tamanho: const Size(360, 110),
    ),
    Estado(
      'oculto',
      'modo privacidade',
      (_) => SsPrivacyScope(
        hidden: true,
        child: _pad(
          const SsMoneyText(
            r'Aprovar a compra de R$ 12.480,90 do fornecedor (limite de R$ 10.000,00 por pedido).',
            style: TextStyle(fontSize: 14),
          ),
        ),
      ),
      tamanho: const Size(360, 110),
    ),
  ],
);
