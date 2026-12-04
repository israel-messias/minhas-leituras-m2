import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minhas_leituras/core/view_state.dart';
import 'package:minhas_leituras/features/auth/session_view_model.dart';
import 'package:minhas_leituras/features/books/book_info.dart';
import 'package:minhas_leituras/features/books/open_library_service.dart';
import 'package:minhas_leituras/features/books/search_view_model.dart';
import 'package:minhas_leituras/features/scanner/camera_permission_gateway.dart';
import 'package:minhas_leituras/features/scanner/scanner_view_model.dart';

import '../support/fakes.dart';

http.Response _docs(String title) => http.Response(
  jsonEncode({
    'docs': [
      {'title': title},
    ],
  }),
  200,
);

void main() {
  group('SearchViewModel', () {
    test('resposta antiga não sobrescreve busca mais nova', () async {
      final pending = <String, Completer<http.Response>>{};
      final service = OpenLibraryService(
        client: MockClient((req) {
          final c = Completer<http.Response>();
          pending[req.url.queryParameters['q']!] = c;
          return c.future;
        }),
      );
      final vm = SearchViewModel(service);

      final first = vm.search('machado');
      final second = vm.search('clarice');
      await pumpEventQueue();
      pending['clarice']!.complete(_docs('A Hora da Estrela'));
      await second;
      pending['machado']!.complete(_docs('Dom Casmurro'));
      await first;

      final state = vm.state as SuccessState<List<BookInfo>>;
      expect(state.data.single.title, 'A Hora da Estrela');
    });

    test('erro e retry voltam ao sucesso', () async {
      var fail = true;
      final vm = SearchViewModel(
        OpenLibraryService(
          client: MockClient(
            (_) async => fail ? http.Response('', 500) : _docs('Iracema'),
          ),
        ),
      );
      await vm.search('iracema');
      expect(vm.state, isA<ErrorState<List<BookInfo>>>());
      fail = false;
      await vm.retry();
      expect(vm.state, isA<SuccessState<List<BookInfo>>>());
    });

    test('consulta curta é rejeitada sem chamar a rede', () async {
      var calls = 0;
      final vm = SearchViewModel(
        OpenLibraryService(
          client: MockClient((_) async {
            calls++;
            return _docs('x');
          }),
        ),
      );
      await vm.search(' a ');
      expect(vm.state, isA<ErrorState<List<BookInfo>>>());
      expect(calls, 0);
    });
  });

  group('SessionViewModel', () {
    test('login inválido publica erro e válido autentica', () async {
      final auth = FakeAuthService();
      final vm = SessionViewModel(auth);
      await pumpEventQueue();
      expect(vm.status, SessionStatus.unauthenticated);

      await vm.signIn('ana@teste.invalid', 'errada');
      expect(vm.error, 'E-mail ou senha incorretos.');

      await vm.signIn('ana@teste.invalid', 'segredo123');
      await pumpEventQueue();
      expect(vm.status, SessionStatus.authenticated);
      expect(vm.error, isNull);
    });

    test('logout limpa dados locais do usuário antes de sair', () async {
      final auth = FakeAuthService();
      final cleared = <String>[];
      final vm = SessionViewModel(
        auth,
        onSignedOut: (uid) async => cleared.add(uid),
      );
      await vm.signIn('ana@teste.invalid', 'segredo123');
      await pumpEventQueue();
      final uid = vm.user!.uid;

      await vm.signOut();
      await pumpEventQueue();
      expect(cleared, [uid]);
      expect(vm.status, SessionStatus.unauthenticated);
    });
  });

  group('ScannerViewModel', () {
    test('mapeia permissão negada, bloqueada e concedida', () async {
      final gateway = FakeCameraGateway(CameraAccess.denied);
      final vm = ScannerViewModel(gateway);
      await vm.requestAccess();
      expect(vm.phase, ScannerPhase.denied);

      gateway.result = CameraAccess.permanentlyDenied;
      await vm.requestAccess();
      expect(vm.phase, ScannerPhase.permanentlyDenied);

      gateway.result = CameraAccess.granted;
      await vm.requestAccess();
      expect(vm.phase, ScannerPhase.scanning);
    });
  });
}
