// v1.50.0: "Esqueci a senha" e escolher/entrar em empresa (minhasuite/issues#244). E-mail sem @, senha curta,
// confirmação diferente, token tirado do link colado, erro do servidor no campo, busca por CNPJ e "Criar" ausente
// sem onCreate.
import 'dart:io';

import 'package:componentes_ui/componentes_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget Function(BuildContext) home) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: AppTheme.light,
  locale: const Locale('pt', 'BR'),
  supportedLocales: SsStrings.supportedLocales,
  localizationsDelegates: const [SsStrings.delegate, ...GlobalMaterialLocalizations.delegates],
  home: Builder(builder: home),
);

/// "Confira seu e-mail" tem ilustração animada: sem pumpAndSettle.
Future<void> _espera(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Finder _campo(String chave) => find.descendant(of: find.byKey(ValueKey(chave)), matching: find.byType(EditableText));

void main() {
  test('versão 1.100.0; seção no README, linha em Versões e o paridade.yml', () {
    expect(ssComponentesUiVersion, '1.100.0');
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 1.100.0'));
    final readme = File('../README.md').readAsStringSync();
    expect(readme, contains('## v1.50.0: esqueci a senha e escolher empresa'));
    expect(readme, contains('- `v1.50.0` ('));
    final par = File('../paridade.yml').readAsStringSync();
    for (final peca in [
      'SsForgotPasswordScreen:',
      'SsResetPasswordScreen:',
      'SsCompanyChooseScreen:',
      'SsCompanyPromptDialog:',
    ]) {
      expect(par, contains(peca));
    }
  });

  group('ssResetToken', () {
    test('tira o token do link inteiro ou devolve o token solto', () {
      expect(ssResetToken('https://meugestor.minhasuite.com/redefinir-senha?token=abc.123--x'), 'abc.123--x');
      expect(ssResetToken('  https://x.com/redefinir-senha?foo=1&token=tok%2B1 \n'), 'tok+1');
      expect(ssResetToken('  só-o-token  '), 'só-o-token');
      expect(ssResetToken(''), '');
    });
  });

  group('SsForgotPasswordScreen', () {
    testWidgets('e-mail sem @ é erro embaixo do campo e não chama o app', (t) async {
      final pedidos = <String>[];
      await t.pumpWidget(
        _app(
          (_) => SsForgotPasswordScreen(
            email: 'ana.email.com',
            onRequest: (e) async {
              pedidos.add(e);
              return null;
            },
            onReset: (_, _) async => null,
          ),
        ),
      );
      await t.tap(find.text('Enviar link'));
      await t.pumpAndSettle();
      expect(pedidos, isEmpty);
      expect(find.text('Confira o e-mail: falta o @ ou o domínio'), findsOneWidget);
    });

    testWidgets('a validade só aparece quando o app passa', (t) async {
      await t.pumpWidget(
        _app((_) => SsForgotPasswordScreen(onRequest: (_) async => null, onReset: (_, _) async => null)),
      );
      expect(find.textContaining('vale por'), findsNothing);
      await t.pumpWidget(
        _app(
          (_) => SsForgotPasswordScreen(
            linkValidity: const Duration(hours: 6),
            onRequest: (_) async => null,
            onReset: (_, _) async => null,
          ),
        ),
      );
      expect(find.textContaining('Ele vale por 6 horas.'), findsOneWidget);
      expect(SsStrings.pt.forgotLinkValidity(const Duration(minutes: 30)), 'Ele vale por 30 minutos.');
    });

    testWidgets('envia, mostra "Confira seu e-mail" e o erro do servidor fica no campo', (t) async {
      var resposta = <String, String>{SsPasswordResetFields.email: 'Esse e-mail não é válido.'};
      await t.pumpWidget(
        _app(
          (_) => SsForgotPasswordScreen(
            email: 'ana@email.com',
            onRequest: (_) async => resposta.isEmpty ? null : resposta,
            onReset: (_, _) async => null,
          ),
        ),
      );
      await t.tap(find.text('Enviar link'));
      await t.pumpAndSettle();
      expect(find.text('Esse e-mail não é válido.'), findsOneWidget);
      resposta = {};
      await t.tap(find.text('Enviar link'));
      await _espera(t);
      expect(find.text('Confira seu e-mail'), findsOneWidget);
      expect(find.text('Colar o link aqui no app'), findsOneWidget);
    });

    testWidgets('exceção no callback vira o erro genérico acima do botão', (t) async {
      await t.pumpWidget(
        _app(
          (_) => SsForgotPasswordScreen(
            email: 'ana@email.com',
            onRequest: (_) async => throw StateError('rede'),
            onReset: (_, _) async => null,
          ),
        ),
      );
      await t.tap(find.text('Enviar link'));
      await t.pumpAndSettle();
      expect(find.text('Algo deu errado. Tente de novo.'), findsOneWidget);
    });

    testWidgets('fluxo inteiro: colar o link, trocar e voltar com true', (t) async {
      final trocas = <(String, String)>[];
      final voltas = <bool>[];
      await t.pumpWidget(
        _app(
          (ctx) => Scaffold(
            body: TextButton(
              onPressed: () async => voltas.add(
                await showSsForgotPassword(
                  ctx,
                  email: 'ana@email.com',
                  onRequest: (_) async => null,
                  onReset: (token, senha) async {
                    trocas.add((token, senha));
                    return null;
                  },
                ),
              ),
              child: const Text('esqueci'),
            ),
          ),
        ),
      );
      await t.tap(find.text('esqueci'));
      await t.pumpAndSettle();
      await t.tap(find.text('Enviar link'));
      await _espera(t);
      await t.tap(find.text('Colar o link aqui no app'));
      await t.pumpAndSettle();
      await t.enterText(_campo('ss-reset-token'), 'https://app.com/redefinir-senha?token=TOK123');
      await t.enterText(_campo('ss-reset-password'), 'senha-nova');
      await t.enterText(_campo('ss-reset-confirm'), 'senha-nova');
      await t.tap(find.text('Salvar senha'));
      await t.pumpAndSettle();
      expect(trocas, [('TOK123', 'senha-nova')]);
      expect(voltas, [true]);
      expect(find.text('esqueci'), findsOneWidget);
      expect(find.text('Senha alterada. Entre com a senha nova.'), findsOneWidget);
    });
  });

  group('SsResetPasswordScreen', () {
    Future<List<(String, String)>> abre(WidgetTester t, {Map<String, String>? resposta}) async {
      final trocas = <(String, String)>[];
      await t.pumpWidget(
        _app(
          (_) => SsResetPasswordScreen(
            onReset: (token, senha) async {
              trocas.add((token, senha));
              return resposta;
            },
          ),
        ),
      );
      return trocas;
    }

    testWidgets('senha curta não envia', (t) async {
      final trocas = await abre(t);
      await t.enterText(_campo('ss-reset-token'), 'TOK123');
      await t.enterText(_campo('ss-reset-password'), '1234567');
      await t.enterText(_campo('ss-reset-confirm'), '1234567');
      await t.tap(find.text('Salvar senha'));
      await t.pumpAndSettle();
      expect(trocas, isEmpty);
      expect(find.text('Use pelo menos 8 caracteres'), findsOneWidget);
    });

    testWidgets('confirmação diferente não envia', (t) async {
      final trocas = await abre(t);
      await t.enterText(_campo('ss-reset-token'), 'TOK123');
      await t.enterText(_campo('ss-reset-password'), '12345678');
      await t.enterText(_campo('ss-reset-confirm'), '12345679');
      await t.tap(find.text('Salvar senha'));
      await t.pumpAndSettle();
      expect(trocas, isEmpty);
      expect(find.text('As senhas não conferem'), findsOneWidget);
    });

    testWidgets('link vencido fica embaixo do campo do link', (t) async {
      final trocas = await abre(t, resposta: {SsPasswordResetFields.token: 'Esse link venceu.'});
      await t.enterText(_campo('ss-reset-token'), 'TOK123');
      await t.enterText(_campo('ss-reset-password'), '12345678');
      await t.enterText(_campo('ss-reset-confirm'), '12345678');
      await t.tap(find.text('Salvar senha'));
      await t.pumpAndSettle();
      expect(trocas, hasLength(1));
      expect(find.text('Esse link venceu.'), findsOneWidget);
    });
  });

  group('SsCompanyChooseScreen', () {
    final muitas = [
      for (var i = 1; i <= 9; i++)
        SsCompanyOption(id: '$i', name: 'Empresa $i', document: '${i}2345678000190', lastUsedAt: DateTime(2026, 1, i)),
    ];

    testWidgets('a última usada vem primeiro e a busca acha pelo CNPJ', (t) async {
      final entradas = <String>[];
      await t.pumpWidget(
        _app(
          (_) => SsCompanyChooseScreen(
            companies: muitas,
            onEnter: (c) async {
              entradas.add(c.id);
              return null;
            },
            onJoin: (_) async => null,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Última usada'), findsOneWidget);
      expect(t.getTopLeft(find.text('Empresa 9')).dy, lessThan(t.getTopLeft(find.text('Empresa 8')).dy));
      await t.enterText(find.byKey(const ValueKey('ss-company-search')), '42.345.678');
      await t.pumpAndSettle();
      expect(find.text('Empresa 4'), findsOneWidget);
      expect(find.text('Empresa 9'), findsNothing);
      await t.tap(find.text('Empresa 4'));
      await t.pumpAndSettle();
      expect(entradas, ['4']);
    });

    testWidgets('busca só a partir de 8 empresas', (t) async {
      await t.pumpWidget(
        _app(
          (_) => SsCompanyChooseScreen(
            companies: muitas.take(8).toList(),
            onEnter: (_) async => null,
            onJoin: (_) async => null,
          ),
        ),
      );
      expect(find.byKey(const ValueKey('ss-company-search')), findsNothing);
    });

    testWidgets('sem onCreate não há "Criar"; com, aparece', (t) async {
      await t.pumpWidget(
        _app((_) => SsCompanyChooseScreen(companies: const [], onEnter: (_) async => null, onJoin: (_) async => null)),
      );
      expect(find.textContaining('Criar'), findsNothing);
      expect(find.text('Entrar com código'), findsOneWidget);
      await t.pumpWidget(
        _app(
          (_) => SsCompanyChooseScreen(
            companies: const [],
            onEnter: (_) async => null,
            onJoin: (_) async => null,
            onCreate: (_) async => null,
          ),
        ),
      );
      expect(find.text('Criar empresa'), findsOneWidget);
    });

    testWidgets('aceitar o convite entra na empresa; recusar avisa', (t) async {
      final log = <String>[];
      const convite = SsCompanyInvite(
        id: 'c1',
        company: SsCompanyOption(id: '7', name: 'Loja Central'),
        title: 'Loja Central convidou você',
      );
      await t.pumpWidget(
        _app(
          (_) => SsCompanyChooseScreen(
            companies: const [],
            invites: const [convite],
            onEnter: (c) async {
              log.add('entrar ${c.id}');
              return null;
            },
            onAccept: (i) async {
              log.add('aceitar ${i.id}');
              return null;
            },
            onDecline: (i) async {
              log.add('recusar ${i.id}');
              return null;
            },
            onJoin: (_) async => null,
          ),
        ),
      );
      await t.tap(find.text('Aceitar'));
      await t.pumpAndSettle();
      expect(log, ['aceitar c1', 'entrar 7']);
      await t.tap(find.text('Recusar'));
      await t.pumpAndSettle();
      expect(log.last, 'recusar c1');
      expect(find.text('Convite de Loja Central recusado.'), findsOneWidget);
    });

    testWidgets('código: erro do servidor fica no campo e o diálogo continua aberto', (t) async {
      final codigos = <String>[];
      await t.pumpWidget(
        _app(
          (ctx) => Scaffold(
            body: TextButton(
              onPressed: () => showSsJoinCompanyCode(
                ctx,
                code: 'abc123',
                onJoin: (c) async {
                  codigos.add(c);
                  return codigos.length == 1 ? {SsCompanyFields.code: 'Código inválido.'} : null;
                },
              ),
              child: const Text('codigo'),
            ),
          ),
        ),
      );
      await t.tap(find.text('codigo'));
      await t.pumpAndSettle();
      expect(find.text('Convite para entrar numa empresa'), findsOneWidget);
      await t.tap(find.text('Entrar'));
      await t.pumpAndSettle();
      expect(find.text('Código inválido.'), findsOneWidget);
      await t.tap(find.text('Entrar'));
      await t.pumpAndSettle();
      expect(codigos, ['abc123', 'abc123']);
      expect(find.text('Convite para entrar numa empresa'), findsNothing);
    });
  });
}
