import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minhas_leituras/app.dart';
import 'package:minhas_leituras/features/auth/auth_service.dart';
import 'package:minhas_leituras/features/readings/reading.dart';

import '../support/fakes.dart';

void main() {
  const user = AppUser(uid: 'userA', email: 'ana@teste.invalid');

  testWidgets(
    'sem sessão, a tela protegida não aparece e o login valida campos',
    (tester) async {
      final deps = await buildFakeDependencies(
        auth: FakeAuthService(),
        remote: FakeRemoteSource(),
      );
      await tester.pumpWidget(MinhasLeiturasApp(deps: deps));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('readings_list')), findsNothing);
      expect(find.text('Entre para ver sua lista'), findsOneWidget);
      await tester.tap(find.byKey(const Key('login_submit')));
      await tester.pump();
      expect(find.text('Informe um e-mail válido'), findsOneWidget);
      expect(find.text('Mínimo de 6 caracteres'), findsOneWidget);
    },
  );

  testWidgets(
    'erro mostra mensagem e "Tentar novamente" leva ao estado vazio',
    (tester) async {
      final remote = FakeRemoteSource()..offline = true;
      final deps = await buildFakeDependencies(
        auth: FakeAuthService(initialUser: user),
        remote: remote,
      );
      await tester.pumpWidget(MinhasLeiturasApp(deps: deps));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('readings_error')), findsOneWidget);
      expect(
        find.text('Sem conexão e nenhum dado salvo neste aparelho.'),
        findsOneWidget,
      );

      remote.offline = false;
      remote.gate = Completer<void>();
      await tester.tap(find.byKey(const Key('retry')));
      await tester.pump();
      expect(find.byKey(const Key('readings_loading')), findsOneWidget);
      remote.gate!.complete();
      remote.gate = null;
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('readings_error')), findsNothing);
      expect(find.byKey(const Key('readings_empty')), findsOneWidget);
    },
  );

  testWidgets('offline exibe faixa com horário do cache e desativa Adicionar', (
    tester,
  ) async {
    final remote = FakeRemoteSource();
    final deps = await buildFakeDependencies(
      auth: FakeAuthService(initialUser: user),
      remote: remote,
    );
    await remote.create(
      const Reading(
        id: '',
        ownerId: 'userA',
        title: 'Vidas Secas',
        author: 'G. Ramos',
      ),
    );
    await tester.pumpWidget(MinhasLeiturasApp(deps: deps));
    await tester.pumpAndSettle();
    expect(find.text('Vidas Secas'), findsOneWidget);

    remote.offline = true;
    await tester.tap(find.byKey(const Key('refresh')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('offline_banner')), findsOneWidget);
    expect(find.textContaining('dados salvos às 14:32'), findsOneWidget);
    expect(find.text('Vidas Secas'), findsOneWidget);
    final fab = tester.widget<FloatingActionButton>(
      find.byKey(const Key('add_reading')),
    );
    expect(fab.onPressed, isNull);
  });

  testWidgets('criar pelo formulário adiciona item à lista', (tester) async {
    final remote = FakeRemoteSource();
    final deps = await buildFakeDependencies(
      auth: FakeAuthService(initialUser: user),
      remote: remote,
    );
    await tester.pumpWidget(MinhasLeiturasApp(deps: deps));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add_reading')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('form_title')),
      'Capitães da Areia',
    );
    await tester.enterText(find.byKey(const Key('form_author')), 'Jorge Amado');
    await tester.tap(find.byKey(const Key('form_save')));
    await tester.pumpAndSettle();

    expect(find.text('Capitães da Areia'), findsOneWidget);
    expect(remote.docs.values.single.ownerId, 'userA');
  });
}
