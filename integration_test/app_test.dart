// Jornada crítica no Android com Firebase Emulator Suite (Auth + Firestore
// com firestore.rules). Somente as bordas externas são controladas:
// HTTP da Open Library (MockClient), permissão da câmera (negada) e uma
// chave para simular perda de rede na fonte remota.
//
// Executar (emuladores ativos no host):
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/app_test.dart \
//     --dart-define=USE_FIREBASE_EMULATOR=true

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:minhas_leituras/app.dart';
import 'package:minhas_leituras/bootstrap.dart';
import 'package:minhas_leituras/features/readings/reading.dart';
import 'package:minhas_leituras/features/readings/readings_remote_source.dart';
import 'package:minhas_leituras/features/scanner/camera_permission_gateway.dart';

/// Envolve o Firestore real e permite simular ausência de rede.
class SwitchableRemote implements ReadingsRemoteSource {
  SwitchableRemote(this.real);

  final ReadingsRemoteSource real;
  bool offline = false;
  Future<void>? hold;

  Future<void> _check() async {
    if (hold != null) await hold;
    if (offline) throw Exception('unavailable (simulado)');
  }

  @override
  Future<List<Reading>> fetchAll(String uid) async {
    await _check();
    return real.fetchAll(uid);
  }

  @override
  Future<Reading> create(Reading draft) async {
    await _check();
    return real.create(draft);
  }

  @override
  Future<void> update(Reading reading) async {
    await _check();
    return real.update(reading);
  }

  @override
  Future<void> delete(String id) async {
    await _check();
    return real.delete(id);
  }
}

class DeniedCamera implements CameraPermissionGateway {
  @override
  Future<CameraAccess> request() async => CameraAccess.denied;

  @override
  Future<void> openSettings() async {}
}

final openLibraryFake = MockClient((req) async {
  final q = req.url.queryParameters['q'] ?? '';
  if (q.contains('erro')) return http.Response('indisponível', 503);
  return http.Response(
    jsonEncode({
      'docs': [
        {
          'title': 'Dom Casmurro',
          'author_name': ['Machado de Assis'],
          'first_publish_year': 1899,
          'isbn': ['9788572326972'],
        },
        {
          'title': 'Memórias Póstumas de Brás Cubas',
          'author_name': ['Machado de Assis'],
          'first_publish_year': 1881,
        },
      ],
    }),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
});

void evidence(String line) {
  // ignore: avoid_print
  print('EVIDENCIA: $line');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpUntil(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final end = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isNotEmpty) return;
    }
    throw TestFailure('Tempo esgotado esperando $finder');
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await tester.pump(const Duration(milliseconds: 400));
    await binding.takeScreenshot(name);
  }

  testWidgets(
    'jornada: cadastro, CRUD, offline, permissão negada, regras e logout',
    (tester) async {
      late SwitchableRemote remote;
      final deps = await buildDependencies(
        httpClient: openLibraryFake,
        wrapRemote: (real) => remote = SwitchableRemote(real),
        cameraPermission: DeniedCamera(),
        scannerView: (context, onCode) => const SizedBox.shrink(),
      );
      await FirebaseAuth.instance.signOut();

      await tester.pumpWidget(MinhasLeiturasApp(deps: deps));
      await binding.convertFlutterSurfaceToImage();
      await pumpUntil(tester, find.byKey(const Key('login_submit')));
      await shot(tester, '01_login');

      // Cadastro com conta fictícia, com a fonte remota "sem rede".
      final email = 'e2e-${DateTime.now().millisecondsSinceEpoch}@example.com';
      remote.offline = true;
      await tester.tap(find.byKey(const Key('login_toggle')));
      await tester.pump();
      await tester.enterText(find.byKey(const Key('login_email')), email);
      await tester.enterText(
        find.byKey(const Key('login_password')),
        'senha-teste-123',
      );
      await tester.tap(find.byKey(const Key('login_submit')));
      await pumpUntil(tester, find.byKey(const Key('retry')));
      final uidA = FirebaseAuth.instance.currentUser!.uid;
      evidence('cadastro concluido; uid artificial A = $uidA');
      await shot(tester, '02_erro_retry');

      // Retry: loading visível até a fonte responder, depois lista vazia.
      remote.offline = false;
      final gate = Future<void>.delayed(const Duration(seconds: 2));
      remote.hold = gate;
      await tester.tap(find.byKey(const Key('retry')));
      await pumpUntil(tester, find.byKey(const Key('readings_loading')));
      await shot(tester, '03_loading');
      await gate;
      remote.hold = null;
      await pumpUntil(tester, find.byKey(const Key('readings_empty')));
      await shot(tester, '04_vazio');

      // Serviço Web: resultado convertido e falha 503.
      await tester.tap(find.byKey(const Key('open_search')));
      await pumpUntil(tester, find.byKey(const Key('search_field')));
      await tester.enterText(
        find.byKey(const Key('search_field')),
        'erro servidor',
      );
      await tester.tap(find.byKey(const Key('search_submit')));
      await pumpUntil(tester, find.byKey(const Key('search_error')));
      await shot(tester, '06_busca_erro_503');
      await tester.enterText(
        find.byKey(const Key('search_field')),
        'machado de assis',
      );
      await tester.tap(find.byKey(const Key('search_submit')));
      await pumpUntil(tester, find.byKey(const Key('search_results')));
      await tester.tap(find.byKey(const Key('add_Dom Casmurro')));
      await pumpUntil(tester, find.byIcon(Icons.check));
      await shot(tester, '05_busca_resultados');
      Navigator.of(tester.element(find.byKey(const Key('search_field')))).pop();
      await pumpUntil(tester, find.byKey(const Key('reading_Dom Casmurro')));

      // CREATE pelo formulário; o scanner tem a câmera negada.
      await tester.tap(find.byKey(const Key('add_reading')));
      await pumpUntil(tester, find.byKey(const Key('form_title')));
      await tester.tap(find.byKey(const Key('form_scan')));
      await pumpUntil(tester, find.byKey(const Key('scan_fallback')));
      await shot(tester, '08_permissao_negada');
      await tester.tap(find.byKey(const Key('scan_manual')));
      await pumpUntil(tester, find.byKey(const Key('form_save')));
      await tester.enterText(
        find.byKey(const Key('form_title')),
        'E2E - Vidas Secas',
      );
      await tester.enterText(
        find.byKey(const Key('form_author')),
        'Graciliano Ramos',
      );
      await tester.enterText(
        find.byKey(const Key('form_isbn')),
        '9788501067340',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await shot(tester, '09_form_manual');
      await tester.tap(find.byKey(const Key('form_save')));
      await pumpUntil(
        tester,
        find.byKey(const Key('reading_E2E - Vidas Secas')),
      );
      await shot(tester, '07_lista_criado');

      // READ direto no Firestore: documentos associados ao UID.
      final db = FirebaseFirestore.instance;
      final mine = await db
          .collection('readings')
          .where('ownerId', isEqualTo: uidA)
          .get();
      expect(mine.docs, hasLength(2));
      for (final d in mine.docs) {
        expect(d.data()['ownerId'], uidA);
        evidence(
          'READ readings/${d.id} ownerId=${d.data()['ownerId']} title=${d.data()['title']}',
        );
      }

      // UPDATE: situação -> Lido.
      await tester.tap(find.byKey(const Key('reading_E2E - Vidas Secas')));
      await pumpUntil(tester, find.byKey(const Key('form_status')));
      await tester.tap(find.byKey(const Key('form_status')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lido').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('form_save')));
      await pumpUntil(tester, find.text('Graciliano Ramos • Lido'));
      await shot(tester, '10_editado');
      final updated = mine.docs.firstWhere(
        (d) => d.data()['title'] == 'E2E - Vidas Secas',
      );
      final after = await db.collection('readings').doc(updated.id).get();
      expect(after.data()!['status'], 'lido');
      evidence(
        'UPDATE readings/${updated.id} status=${after.data()!['status']}',
      );

      // Offline: lista do cache com horário e escrita bloqueada.
      remote.offline = true;
      await tester.tap(find.byKey(const Key('refresh')));
      await pumpUntil(tester, find.byKey(const Key('offline_banner')));
      expect(find.text('E2E - Vidas Secas'), findsOneWidget);
      await shot(tester, '11_offline_cache');
      evidence(
        'offline: lista exibida a partir do cache local com faixa de origem',
      );
      remote.offline = false;
      await tester.tap(find.byKey(const Key('refresh')));
      await pumpUntil(tester, find.byKey(const Key('readings_list')));
      expect(find.byKey(const Key('offline_banner')), findsNothing);

      // DELETE.
      await tester.tap(find.byKey(const Key('delete_E2E - Vidas Secas')));
      await pumpUntil(tester, find.byKey(const Key('confirm_delete')));
      await tester.tap(find.byKey(const Key('confirm_delete')));
      await pumpUntil(tester, find.text('Leitura removida'));
      expect(find.text('E2E - Vidas Secas'), findsNothing);
      final afterDelete = await db
          .collection('readings')
          .where('ownerId', isEqualTo: uidA)
          .get();
      final stillThere = afterDelete.docs.any((d) => d.id == updated.id);
      expect(stillThere, isFalse);
      evidence(
        'DELETE readings/${updated.id} presente_na_consulta=$stillThere',
      );
      await shot(tester, '12_removido');

      // Logout volta ao login (rota protegida).
      final remaining = mine.docs.firstWhere((d) => d.id != updated.id).id;
      await tester.tap(find.byKey(const Key('logout')));
      await pumpUntil(tester, find.byKey(const Key('login_submit')));
      expect(FirebaseAuth.instance.currentUser, isNull);
      await shot(tester, '13_logout');
      evidence('logout: sessao encerrada e tela de login exibida');

      // Regras: usuário B não lê nem altera o documento de A.
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: 'b-$email',
        password: 'senha-teste-123',
      );
      final uidB = FirebaseAuth.instance.currentUser!.uid;
      for (final op in ['get', 'update']) {
        try {
          final ref = db.collection('readings').doc(remaining);
          op == 'get'
              ? await ref.get()
              : await ref.update({'title': 'invadido'});
          fail('B conseguiu $op no documento de A');
        } on FirebaseException catch (e) {
          expect(e.code, 'permission-denied');
          evidence('NEGADO: uid B=$uidB $op readings/$remaining -> ${e.code}');
        }
      }
      await FirebaseAuth.instance.signOut();

      // Limpeza: A remove o documento restante.
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: 'senha-teste-123',
      );
      await db.collection('readings').doc(remaining).delete();
      final left = await db
          .collection('readings')
          .where('ownerId', isEqualTo: uidA)
          .get();
      expect(left.docs, isEmpty);
      evidence('limpeza: 0 documentos restantes para o uid A');
      await FirebaseAuth.instance.signOut();
    },
  );
}
