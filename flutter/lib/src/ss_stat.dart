import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'density.dart';
import 'space.dart';
import 'ss_list.dart';
import 'motion.dart';
import 'motion_view.dart';
import 'ss_charts.dart';
import 'ss_odometer.dart';
import 'ss_strings.dart';
import 'v15/privacy.dart';
import 'v125/hover_lift.dart';

/// Valor em DM Mono com os centavos menores e apagados: "R$ 1.234" + ",56".
/// Sem vírgula seguida de 2 dígitos no fim, mostra o texto inteiro.
///
/// [countUp]: conta de 0 até o valor (no mesmo formato do texto) quando entra
/// na tela. [roll]: ao mudar, o valor novo rola na vertical (para cima quando
/// aumentou, para baixo quando caiu) em vez de trocar seco.
///
/// v1.14.0: [animate] rola cada dígito como o [SsOdometer] ao mudar (e, com [countUp], parte dos zeros ao entrar
/// na tela). Par do `ss_amount(..., animate: true)`. O [SsKpiCard] e o [SsStatCard] já ligam por padrão.
class SsAmount extends StatelessWidget {
  const SsAmount(
    this.text, {
    super.key,
    this.size = AppType.statNum,
    this.color,
    this.weight = FontWeight.w500,
    this.countUp = false,
    this.roll = false,
    this.animate = false,
  }) : cents = null,
       neutral = false,
       formats = null;

  /// v1.56.0: valor em **centavos** com o sinal escrito e a cor do sentido (o `MoneyText` do Financeiro):
  /// positivo "+R$ 12,00" em `successText`, negativo "-R$ 12,00" em `dangerText`, zero sem sinal em `muted`.
  /// [neutral] (saldo, limite): sem "+" e em `ink`, só o negativo em `dangerText`. [color] fixa manda
  /// (ex.: sobre o [SsAuroraCard]). Sem [formats], o [SsFormats.of] (real, ou o do [SsFormatsScope]).
  /// No [SsPrivacyScope] escondido: "R$ •••" sem sinal e em `ink` (a cor entregaria entrada ou saída).
  const SsAmount.signed(
    int this.cents, {
    super.key,
    this.neutral = false,
    this.formats,
    this.size = AppType.statNum,
    this.color,
    this.weight = FontWeight.w500,
    this.countUp = false,
    this.roll = false,
    this.animate = false,
  }) : text = '';

  /// v1.56.0: os centavos do [SsAmount.signed]; nulo no [SsAmount] de texto pronto.
  final int? cents;

  /// v1.56.0: saldo/limite no [SsAmount.signed] (sem "+" e sem o verde).
  final bool neutral;

  /// v1.56.0: o formato do [SsAmount.signed]; nulo usa o [SsFormats.of].
  final SsFormats? formats;

  /// v1.56.0: o texto do [SsAmount.signed] (para quem precisa só da string, como o `value:` do [SsListRow]):
  /// "+R$ 12,00" (positivo), "-R$ 12,00", "R$ 0,00"; com [neutral], sem o "+". Não esconde nada: no modo
  /// privacidade quem chama troca o texto.
  static String signedText(int cents, {bool neutral = false, SsFormats formats = SsFormats.brl}) {
    final s = formats.money(cents);
    return !neutral && cents > 0 ? '+$s' : s;
  }

  /// v1.56.0: a cor do sentido no tema atual (a do [SsAmount.signed]): negativo `dangerText`; com [neutral],
  /// `ink`; positivo `successText`; zero `muted`.
  static Color signedColor(BuildContext context, num value, {bool neutral = false}) {
    final c = SsColors.of(context);
    if (value < 0) return c.dangerText;
    if (neutral) return c.ink;
    return value > 0 ? c.successText : c.muted;
  }

  /// v1.14.0: odômetro (dígito a dígito) no lugar do [roll].
  final bool animate;

  final String text;
  final double size;
  final Color? color;
  final FontWeight weight;
  final bool countUp;
  final bool roll;

  /// Valor de um texto pronto ("R$ -1.234,56" → -1234.56; "12%" → 12), ou
  /// nulo se não for um número só.
  static double? parse(String text) {
    final m = _numero.firstMatch(text);
    if (m == null) return null;
    final v = double.tryParse('${m.group(3)!.replaceAll('.', '')}.${m.group(5) ?? '0'}');
    if (v == null) return null;
    return '${m.group(1)}${m.group(2)}'.contains('-') ? -v : v;
  }

  /// [v] escrito no formato de [modelo] (mesmo prefixo, casas e milhar), ou
  /// nulo se o modelo não for um número só. Usa o módulo de [v]: o sinal
  /// fica no prefixo do modelo.
  static String? formatLike(String modelo, double v) {
    final m = _numero.firstMatch(modelo);
    if (m == null) return null;
    final casas = m.group(5)?.length ?? 0;
    final fixo = v.abs().toStringAsFixed(casas).split('.');
    var inteiro = fixo[0];
    if (m.group(3)!.contains('.')) {
      inteiro = inteiro.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
    }
    return '${m.group(1)}${m.group(2)}$inteiro${casas > 0 ? ',${fixo[1]}' : ''}${m.group(6)}';
  }

  // prefixo sem dígito, sinal, inteiro (com ou sem milhar), ",decimais", sufixo sem dígito.
  static final _numero = RegExp(r'^(\D*?)(-?)(\d{1,3}(?:\.\d{3})+|\d+)(,(\d+))?(\D*)$');

  /// (inteiro, centavos) — centavos vazio quando não há.
  static (String, String) split(String text) {
    final m = RegExp(r'^(.*)(,\d{2})$').firstMatch(text);
    return m == null ? (text, '') : (m.group(1)!, m.group(2)!);
  }

  @override
  Widget build(BuildContext context) {
    final cents = this.cents;
    if (cents != null) {
      final hidden = SsPrivacyScope.hiddenOf(context);
      return SsAmount(
        signedText(cents, neutral: neutral, formats: formats ?? SsFormats.of(context)),
        size: size,
        weight: weight,
        // Oculto: sem a cor do sentido (o ssPrivacyMask já tira o sinal).
        color: color ?? (hidden ? SsColors.of(context).ink : signedColor(context, cents, neutral: neutral)),
        countUp: countUp,
        roll: roll,
        animate: animate,
      );
    }
    // v0.15: dentro de um SsPrivacyScope(hidden: true), "R$ •••" (e o leitor diz "valor oculto").
    if (SsPrivacyScope.hiddenOf(context)) {
      return Semantics(
        label: SsStrings.of(context).hiddenValue,
        excludeSemantics: true,
        child: _texto(context, ssPrivacyMask(text)),
      );
    }
    if (animate) {
      return SsOdometer(
        text,
        size: size,
        weight: weight,
        color: color ?? SsColors.of(context).ink,
        rollIn: countUp && parse(text) != 0,
      );
    }
    Widget fixo() =>
        roll ? SsRollSwitcher(value: parse(text) ?? text, child: _texto(context, text)) : _texto(context, text);
    final alvo = countUp ? parse(text) : null;
    if (alvo == null || alvo == 0) return fixo();
    // Conta uma vez ao entrar na tela; depois, troca de valor rola (ou é seca).
    return SsTweenInView(
      end: 1,
      duration: const Duration(milliseconds: 700),
      builder: (context, t, _) => t >= 1 ? fixo() : _texto(context, formatLike(text, alvo * t) ?? text),
    );
  }

  Widget _texto(BuildContext context, String text) {
    final (main, cents) = split(text);
    final style = AppTheme.number(context, size: size, weight: weight, color: color ?? SsColors.of(context).ink);
    return Text.rich(
      TextSpan(
        text: main,
        style: style.copyWith(letterSpacing: -size * .03),
        children: [
          if (cents.isNotEmpty)
            TextSpan(
              text: cents,
              style: style.copyWith(fontSize: size * .58, color: style.color!.withValues(alpha: .55)),
            ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.fade,
      softWrap: false,
    );
  }
}

/// Variação numa pílula colorida pelo **sentido**, não pelo sinal: [good]
/// verde, ruim vermelho. Despesa que caiu é `up: false, good: true`.
/// [SsDelta.neutral] (v0.16) é o "0%"/"igual": traço no lugar da seta, cinza.
class SsDelta extends StatelessWidget {
  const SsDelta(this.text, {super.key, required this.up, bool? good, this.onDark = false})
    : good = good ?? up,
      neutral = false;

  /// Sem variação ("0%", "igual ao mês passado"): traço e tom apagado.
  const SsDelta.neutral(this.text, {super.key, this.onDark = false}) : up = false, good = null, neutral = true;

  final String text;
  final bool up;
  final bool? good;

  /// v0.16: sem sentido (nem subiu nem desceu).
  final bool neutral;

  /// Sobre o [SsAuroraCard]: fundo translúcido branco.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final (fg, bg) = switch (good) {
      _ when onDark => (AppColors.onDark, AppColors.onDark.withValues(alpha: .16)),
      true => (c.successText, AppColors.success.withValues(alpha: c.isDark ? .16 : .12)),
      false => (c.dangerText, AppColors.danger.withValues(alpha: c.isDark ? .18 : .12)),
      null => (c.muted, c.field),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(SsSpace.inGroup, SsSpace.fine, SsSpace.inGroup, SsSpace.fine),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            neutral ? Icons.remove_rounded : (up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded),
            size: 13,
            color: fg,
          ),
          const SizedBox(width: SsSpace.fine),
          Text(
            text,
            style: AppTheme.number(context, size: AppType.caption, weight: FontWeight.w500, color: fg),
          ),
        ],
      ),
    );
  }
}

/// Card de indicador: rótulo, número grande, variação e minigráfico na base.
class SsStatCard extends StatelessWidget {
  const SsStatCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.delta,
    this.caption,
    this.spark,
    this.onTap,
    this.valueSize = 28,
    this.tone,
    this.animate = true,
  });

  /// v1.14.0: o número rola dígito a dígito ao mudar ([SsOdometer]); falso volta ao rolar inteiro.
  final bool animate;

  final String label;

  /// Texto pronto (`money(...)`); os centavos ficam menores ([SsAmount]).
  final String value;
  final IconData? icon;
  final SsDelta? delta;
  final String? caption;

  /// Série do minigráfico (sem eixo), da mais antiga para a mais nova.
  final List<double>? spark;
  final VoidCallback? onTap;
  final double valueSize;

  /// Cor do ícone (sucesso, aviso...); sem ela, a da marca.
  final Color? tone;

  Widget? _iconBox(SsColors c) => icon == null
      ? null
      : tone == null
      ? Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, size: 15, color: c.accentText),
        )
      : SsIconTile(icon!, size: 26, tone: tone);

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final hasSpark = spark != null && spark!.length > 1;
    // v1.25: com onTap, o mouse em cima dá a sombra de hover e sobe 2 px ([SsHoverLift]); o toque encolhe.
    return SsHoverLift(
      enabled: onTap != null,
      borderRadius: BorderRadius.circular(d.radiusCard),
      child: SsPressable(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(d.radiusCard),
            boxShadow: AppShadows.card,
            border: c.isDark ? Border.all(color: c.line) : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(d.cardPad, d.cardPad, d.cardPad, hasSpark ? SsSpace.fine : d.cardPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // v1.9.3: o rótulo quebra (até 3 linhas) em vez de cortar com texto grande; se a palavra mais
                    // longa não cabe ao lado do ícone (2 colunas de 360 a 1,6×), o ícone sobe e o rótulo fica com a
                    // largura toda, sem partir a palavra no meio.
                    _StatLabel(label: label, icon: _iconBox(c)),
                    const SizedBox(height: SsSpace.betweenItems),
                    // Encolhe em vez de estourar na grade de 2 colunas em 360 dp.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: SsAmount(value, size: valueSize, countUp: true, roll: true, animate: animate),
                    ),
                    if (delta != null || caption != null) ...[
                      const SizedBox(height: SsSpace.inGroup),
                      Row(
                        children: [
                          ?delta,
                          if (delta != null && caption != null) const SizedBox(width: SsSpace.inGroup),
                          if (caption != null)
                            Flexible(
                              child: Text(
                                caption!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: c.muted, fontSize: AppType.caption),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (hasSpark) SsSparkline(spark!, height: 44, edgeToEdge: true),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rótulo do [SsStatCard]: ícone ao lado; o ícone sobe quando a palavra mais longa não cabe ao lado dele.
class _StatLabel extends StatelessWidget {
  const _StatLabel({required this.label, this.icon});
  final String label;
  final Widget? icon;

  static const _lado = 26.0 + 8;

  @override
  Widget build(BuildContext context) {
    final c = SsColors.of(context);
    final d = SsDensity.of(context);
    final estilo = TextStyle(color: c.muted, fontSize: d.font(AppType.detail), fontWeight: FontWeight.w600);
    final texto = Text(label, maxLines: 3, overflow: TextOverflow.ellipsis, style: estilo);
    if (icon == null) return texto;
    return LayoutBuilder(
      builder: (context, box) {
        var acima = false;
        if (box.maxWidth.isFinite) {
          final palavra = label.split(RegExp(r'\s+')).fold('', (a, b) => b.length > a.length ? b : a);
          final tp = TextPainter(
            text: TextSpan(text: palavra, style: DefaultTextStyle.of(context).style.merge(estilo)),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          )..layout();
          acima = tp.width > box.maxWidth - _lado;
          tp.dispose();
        }
        if (acima) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              icon!,
              const SizedBox(height: SsSpace.inGroup),
              texto,
            ],
          );
        }
        return Row(
          children: [
            icon!,
            const SizedBox(width: SsSpace.inGroup),
            Expanded(child: texto),
          ],
        );
      },
    );
  }
}
