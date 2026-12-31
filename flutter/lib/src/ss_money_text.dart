import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'ss_strings.dart';
import 'v15/privacy.dart';

/// v1.56.0: texto corrido com dinheiro ("Aprovar a compra de R$ 1.234,56 do fornecedor"): cada valor sai em
/// DM Mono ([AppTheme.number]) no tamanho, cor e altura do estilo do texto (peso padrão w500), e o espaço entre o
/// símbolo e o número vira não separável (o "R$" nunca fica sozinho no fim da linha). O resto fica no [style].
///
/// O valor é reconhecido pelo [SsFormats.of] (símbolo antes ou depois, separadores, "-" antes): com o real casa
/// "R$ 1.234,56", "R$1,00" e "-R$ 12,00"; com o [SsFormatsScope] de dólar, "$1,234.56". Dentro do
/// [SsPrivacyScope] escondido, cada valor vira o [ssPrivacyMask] ("R$ •••") e o texto em volta não muda.
class SsMoneyText extends StatelessWidget {
  const SsMoneyText(this.text, {super.key, this.style, this.maxLines, this.overflow});

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  /// O padrão que casa um valor em dinheiro no formato [f].
  static RegExp pattern(SsFormats f) {
    final sym = RegExp.escape(f.currencySymbol);
    final num = '[\\d${RegExp.escape(f.thousandsSeparator)}]+${RegExp.escape(f.decimalSeparator)}\\d{2}';
    return RegExp(f.symbolAfter ? '-?$num\\s?$sym' : '-?$sym\\s?$num');
  }

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final hidden = SsPrivacyScope.hiddenOf(context);
    final number = AppTheme.number(
      context,
      size: base.fontSize ?? AppType.detail,
      weight: base.fontWeight ?? FontWeight.w500,
      color: base.color,
    ).copyWith(height: base.height);
    final spans = <TextSpan>[];
    var at = 0;
    for (final m in pattern(SsFormats.of(context)).allMatches(text)) {
      if (m.start > at) spans.add(TextSpan(text: text.substring(at, m.start)));
      final value = m[0]!.replaceAll(RegExp(r'\s'), SsFormats.nbsp);
      spans.add(TextSpan(text: hidden ? ssPrivacyMask(value) : value, style: number));
      at = m.end;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
    return Text.rich(
      TextSpan(children: spans),
      style: style,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
