// v1.143.0 (minhasuite/issues#536, achado de meu-financeiro#216): com fonte grande (escala ≥ 1,3×) o valor e a
// legenda do SsListItem descem para baixo do título, alinhados à esquerda, sem estourar em 360 dp; em 1,0× a linha
// fica como sempre (valor à direita, na linha do título). Versão, seção do README e catálogo.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _titulo = 'Supermercado Bom Preço do Centro da Cidade';
const _valor = 'R\$ 12.345,67';

Future<void> _pump(WidgetTester t, Widget item, {double escala = 1.0}) async {
  t.view.physicalSize = const Size(360, 780);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(escala)),
          child: Scaffold(
            body: Align(alignment: Alignment.topCenter, child: item),
          ),
        ),
      ),
    ),
  );
  await t.pump();
}

SsListItem _completo({Widget? leading = const SsAvatar('Ana Souza')}) => SsListItem(
  leading: leading,
  title: _titulo,
  subtitle: 'Alimentação · Nubank · parcela 3 de 10',
  value: _valor,
  valueCaption: '12/03',
  trailing: const Icon(Icons.chevron_right_rounded),
  onTap: () {},
);

void main() {
  test('versão 1.143.0; seção no README acima da v1.142.0, linha em Versões e catálogo', () {
    expect(ssComponentesUiVersion, '1.143.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.143.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.143.0: fonte grande'));
    expect(readme, contains('- `v1.143.0` ('));
    expect(readme, contains('ref: v1.143.0'));
    expect(readme, contains('minhasuite/issues#536'));
    expect(readme.indexOf('## v1.143.0'), lessThan(readme.indexOf('## v1.142.0')));
    expect(File('test/catalogo.dart').readAsStringSync(), contains('comV11430('));
    expect(SsListItem.bigTextScale, 1.3);
  });

  testWidgets('1,6× em 360 dp: valor e legenda embaixo do título, alinhados à esquerda, sem estourar', (t) async {
    await _pump(t, _completo(), escala: 1.6);
    expect(t.takeException(), isNull);
    final titulo = t.getTopLeft(find.text(_titulo));
    final valor = t.getTopLeft(find.text(_valor));
    final legenda = t.getTopLeft(find.text('12/03'));
    final sub = t.getBottomLeft(find.text('Alimentação · Nubank · parcela 3 de 10'));
    expect(valor.dy, greaterThan(titulo.dy));
    expect(valor.dy, greaterThanOrEqualTo(sub.dy));
    expect(valor.dx, moreOrLessEquals(titulo.dx, epsilon: .01));
    expect(legenda.dx, moreOrLessEquals(titulo.dx, epsilon: .01));
    expect(legenda.dy, greaterThan(valor.dy));
    // O valor inteiro, sem reticência (dinheiro).
    final texto = t.widget<Text>(find.text(_valor));
    expect(texto.overflow, isNull);
    expect(texto.maxLines, isNull);
    // O título continua com a reticência e o trailing no lugar (à direita de tudo).
    expect(t.widget<Text>(find.text(_titulo)).overflow, TextOverflow.ellipsis);
    expect(t.getTopLeft(find.byIcon(Icons.chevron_right_rounded)).dx, greaterThan(t.getTopRight(find.text(_valor)).dx));
  });

  testWidgets('1,0× em 360 dp: valor na linha do título e à direita dele, como antes', (t) async {
    await _pump(t, _completo());
    expect(t.takeException(), isNull);
    final titulo = t.getRect(find.text(_titulo));
    final valor = t.getRect(find.text(_valor));
    expect(valor.top, moreOrLessEquals(titulo.top, epsilon: 4));
    expect(valor.left, greaterThan(titulo.right));
    // A legenda fica embaixo do valor, alinhada pelo fim.
    expect(t.getRect(find.text('12/03')).right, moreOrLessEquals(valor.right, epsilon: .01));
  });

  testWidgets('1,29× ainda é o layout de sempre; 1,3× já desce', (t) async {
    await _pump(t, _completo(), escala: 1.29);
    expect(t.getRect(find.text(_valor)).left, greaterThan(t.getRect(find.text(_titulo)).right));
    await _pump(t, _completo(), escala: 1.3);
    expect(t.getTopLeft(find.text(_valor)).dx, moreOrLessEquals(t.getTopLeft(find.text(_titulo)).dx, epsilon: .01));
  });

  testWidgets('1,6× sem leading, sem valor e só com valor (sem legenda): nada estoura', (t) async {
    await _pump(t, _completo(leading: null), escala: 1.6);
    expect(t.takeException(), isNull);
    expect(t.getTopLeft(find.text(_valor)).dx, moreOrLessEquals(t.getTopLeft(find.text(_titulo)).dx, epsilon: .01));

    await _pump(t, const SsListItem(title: _titulo, subtitle: 'Sem valor', icon: Icons.label_outline), escala: 1.6);
    expect(t.takeException(), isNull);

    await _pump(t, const SsListItem(title: _titulo, value: _valor, valueTone: SsTone.danger), escala: 1.6);
    expect(t.takeException(), isNull);
    expect(t.getTopLeft(find.text(_valor)).dy, greaterThan(t.getTopLeft(find.text(_titulo)).dy));
  });
}
