// v1.48.0: peças de conta (minhasuite/issues#213). Folha de trocar/criar senha com validação de 8, confirmação e
// erro do servidor no campo; "Sair" que só confirma com itens sem enviar; "Excluir conta" que pede EXCLUIR.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget Function(BuildContext) home, {Locale locale = const Locale('pt', 'BR')}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: AppTheme.light,
  locale: locale,
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Scaffold(body: Builder(builder: home)),
);

Finder _campo(String chave) =>
    find.descendant(of: find.byKey(ValueKey('ss-password-$chave')), matching: find.byType(EditableText));

/// Abre a folha com um botão; [respostas] devolve o que o "servidor" responde a cada envio.
Future<({List<SsPasswordChange> envios, List<bool> voltas})> _abre(
  WidgetTester t, {
  bool hasPassword = true,
  Future<Map<String, String>?> Function(SsPasswordChange c)? onSubmit,
}) async {
  final envios = <SsPasswordChange>[];
  final voltas = <bool>[];
  await t.pumpWidget(
    _app(
      (ctx) => TextButton(
        onPressed: () async => voltas.add(
          await showSsChangePasswordSheet(
            ctx,
            hasPassword: hasPassword,
            onSubmit: (c) async {
              envios.add(c);
              return onSubmit == null ? null : onSubmit(c);
            },
          ),
        ),
        child: const Text('abrir'),
      ),
    ),
  );
  await t.tap(find.text('abrir'));
  await t.pumpAndSettle();
  return (envios: envios, voltas: voltas);
}

Future<void> _salva(WidgetTester t) async {
  await t.tap(find.text('Salvar senha'));
  await t.pumpAndSettle();
}

void main() {
  test('versão 1.100.0; seção no README, linha em Versões e o paridade.yml', () {
    expect(ssComponentesUiVersion, '1.100.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.100.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.48.0: peças de conta'));
    expect(readme, contains('- `v1.48.0` ('));
    final par = File('../paridade.yml').readAsStringSync();
    expect(par, contains('showSsDeleteAccount: "Ss::ConfirmDangerComponent"'));
    expect(par, contains('SsChangePasswordForm:'));
  });

  test('textos: palavra de conta separada do irreversibleWord e genericError igual', () {
    expect(SsStrings.pt.deleteAccountWord, 'EXCLUIR');
    expect(SsStrings.en.deleteAccountWord, 'DELETE');
    expect(SsStrings.es.deleteAccountWord, 'ELIMINAR');
    expect(SsStrings.pt.irreversibleWord, 'APAGAR');
    expect(SsStrings.pt.genericError, 'Algo deu errado. Tente de novo.');
    expect(SsStrings.pt.logoutPendingTitle(1), 'Sair com 1 item sem enviar?');
    expect(SsStrings.pt.logoutPendingTitle(2), 'Sair com 2 itens sem enviar?');
    expect(SsStrings.pt.passwordMinLength(8), 'Use pelo menos 8 caracteres');
  });

  group('showSsChangePasswordSheet', () {
    testWidgets('nova com menos de 8 não envia e diz o mínimo embaixo do campo', (t) async {
      final r = await _abre(t);
      expect(find.text('Trocar senha'), findsOneWidget);
      await t.enterText(_campo('current'), 'antiga123');
      await t.enterText(_campo('new'), '1234567');
      await t.enterText(_campo('confirm'), '1234567');
      await _salva(t);
      expect(r.envios, isEmpty);
      // A dica fixa e o erro dizem o mesmo; o erro substitui a dica.
      expect(find.text('Use pelo menos 8 caracteres'), findsOneWidget);
      expect(find.text('Salvar senha'), findsOneWidget);
    });

    testWidgets('confirmação diferente não envia', (t) async {
      final r = await _abre(t);
      await t.enterText(_campo('current'), 'antiga123');
      await t.enterText(_campo('new'), '12345678');
      await t.enterText(_campo('confirm'), '12345679');
      await _salva(t);
      expect(r.envios, isEmpty);
      expect(find.text('As senhas não conferem'), findsOneWidget);
    });

    testWidgets('erro do servidor aparece no campo certo e a folha fica aberta; digitar apaga', (t) async {
      final r = await _abre(t, onSubmit: (_) async => {SsPasswordFields.current: 'Senha atual incorreta.'});
      await t.enterText(_campo('current'), 'errada123');
      await t.enterText(_campo('new'), '12345678');
      await t.enterText(_campo('confirm'), '12345678');
      await _salva(t);
      expect(r.envios.single.currentPassword, 'errada123');
      expect(r.envios.single.password, '12345678');
      expect(r.envios.single.passwordConfirmation, '12345678');
      final erro = find.text('Senha atual incorreta.');
      expect(erro, findsOneWidget);
      expect(find.ancestor(of: erro, matching: find.byKey(const ValueKey('ss-password-current'))), findsOneWidget);
      expect(r.voltas, isEmpty);
      await t.enterText(_campo('current'), 'certa1234');
      await t.pump();
      expect(find.text('Senha atual incorreta.'), findsNothing);
    });

    testWidgets('erro sem campo vira aviso; exceção mostra o genericError', (t) async {
      var vez = 0;
      await _abre(
        t,
        onSubmit: (_) async => vez++ == 0 ? {'base': 'Sem conexão com o servidor.'} : throw StateError('x'),
      );
      await t.enterText(_campo('current'), 'antiga123');
      await t.enterText(_campo('new'), '12345678');
      await t.enterText(_campo('confirm'), '12345678');
      await _salva(t);
      expect(find.text('Sem conexão com o servidor.'), findsOneWidget);
      await _salva(t);
      expect(find.text('Algo deu errado. Tente de novo.'), findsOneWidget);
    });

    testWidgets('deu certo: fecha, devolve true e avisa "Senha salva."', (t) async {
      final r = await _abre(t);
      await t.enterText(_campo('current'), 'antiga123');
      await t.enterText(_campo('new'), '12345678');
      await t.enterText(_campo('confirm'), '12345678');
      await _salva(t);
      expect(r.voltas, [true]);
      expect(find.text('Salvar senha'), findsNothing);
      expect(find.text('Senha salva.'), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
    });

    testWidgets('modo criar (conta só Google): sem senha atual, título "Criar senha"', (t) async {
      final r = await _abre(t, hasPassword: false);
      expect(find.text('Criar senha'), findsOneWidget);
      expect(find.byKey(const ValueKey('ss-password-current')), findsNothing);
      expect(find.text(SsStrings.pt.passwordCreateHint), findsOneWidget);
      await t.enterText(_campo('new'), '12345678');
      await t.enterText(_campo('confirm'), '12345678');
      await _salva(t);
      expect(r.envios.single.currentPassword, '');
      expect(r.voltas, [true]);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
    });
  });

  group('ssConfirmLogout', () {
    Future<(List<bool>, List<String>)> sair(WidgetTester t, int pending) async {
      final voltas = <bool>[];
      final saiu = <String>[];
      await t.pumpWidget(
        _app(
          (ctx) => TextButton(
            onPressed: () async =>
                voltas.add(await ssConfirmLogout(ctx, pending: pending, onLogout: () => saiu.add('saiu'))),
            child: const Text('sair'),
          ),
        ),
      );
      await t.tap(find.text('sair'));
      await t.pumpAndSettle();
      return (voltas, saiu);
    }

    testWidgets('0 pendências: sai direto, sem diálogo', (t) async {
      final (voltas, saiu) = await sair(t, 0);
      expect(find.byType(SsConfirmDialog), findsNothing);
      expect(saiu, ['saiu']);
      expect(voltas, [true]);
    });

    testWidgets('1 pendência: confirma no singular; Cancelar não sai', (t) async {
      final (voltas, saiu) = await sair(t, 1);
      expect(find.text('Sair com 1 item sem enviar?'), findsOneWidget);
      expect(find.text('Sair mesmo assim'), findsOneWidget);
      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      expect(saiu, isEmpty);
      expect(voltas, [false]);
    });

    testWidgets('2 pendências: confirma no plural e "Sair mesmo assim" sai', (t) async {
      final (voltas, saiu) = await sair(t, 2);
      expect(find.text('Sair com 2 itens sem enviar?'), findsOneWidget);
      await t.tap(find.text('Sair mesmo assim'));
      await t.pumpAndSettle();
      expect(saiu, ['saiu']);
      expect(voltas, [true]);
    });
  });

  group('showSsDeleteAccount', () {
    Future<List<bool>> abre(WidgetTester t, {Locale locale = const Locale('pt', 'BR')}) async {
      final voltas = <bool>[];
      await t.pumpWidget(
        _app(
          (ctx) => TextButton(
            onPressed: () async =>
                voltas.add(await showSsDeleteAccount(ctx, title: 'Excluir sua conta?', message: 'Tudo some.')),
            child: const Text('excluir'),
          ),
          locale: locale,
        ),
      );
      await t.tap(find.text('excluir'));
      await t.pumpAndSettle();
      return voltas;
    }

    SsButton botao(WidgetTester t, String rotulo) =>
        t.widget<SsButton>(find.ancestor(of: find.text(rotulo), matching: find.byType(SsButton)));

    testWidgets('o botão só libera com EXCLUIR (APAGAR não serve)', (t) async {
      final voltas = await abre(t);
      expect(botao(t, 'Excluir conta').onPressed, isNull);
      await t.enterText(find.byType(TextField), 'APAGAR');
      await t.pump();
      expect(botao(t, 'Excluir conta').onPressed, isNull);
      await t.enterText(find.byType(TextField), 'excluir');
      await t.pump();
      expect(botao(t, 'Excluir conta').onPressed, isNotNull);
      await t.tap(find.text('Excluir conta'));
      await t.pumpAndSettle();
      expect(voltas, [true]);
    });

    testWidgets('em inglês a palavra é DELETE', (t) async {
      await abre(t, locale: const Locale('en'));
      expect(botao(t, 'Delete account').onPressed, isNull);
      await t.enterText(find.byType(TextField), 'DELETE');
      await t.pump();
      expect(botao(t, 'Delete account').onPressed, isNotNull);
    });
  });
}
