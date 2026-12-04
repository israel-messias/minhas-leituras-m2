import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minhas_leituras/features/scanner/camera_permission_gateway.dart';
import 'package:minhas_leituras/features/scanner/scan_page.dart';
import 'package:minhas_leituras/features/scanner/scanner_view_model.dart';

import '../support/fakes.dart';

void main() {
  final outcomes = <ScanOutcome?>[];

  Future<void> open(WidgetTester tester, FakeCameraGateway gateway) async {
    outcomes.clear();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                outcomes.add(
                  await Navigator.of(context).push<ScanOutcome>(
                    MaterialPageRoute(
                      builder: (_) => ScanPage(
                        viewModel: ScannerViewModel(gateway),
                        scannerView: (context, onCode) => TextButton(
                          key: const Key('fake_camera'),
                          onPressed: () => onCode('9788535914849'),
                          child: const Text('câmera'),
                        ),
                      ),
                    ),
                  ),
                );
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('permissão negada oferece digitar ISBN e devolve ManualEntry', (
    tester,
  ) async {
    await open(tester, FakeCameraGateway(CameraAccess.denied));

    expect(find.byKey(const Key('scan_fallback')), findsOneWidget);
    expect(find.textContaining('Sem acesso à câmera'), findsOneWidget);
    expect(find.byKey(const Key('scan_retry')), findsOneWidget);
    expect(find.byKey(const Key('fake_camera')), findsNothing);

    await tester.tap(find.byKey(const Key('scan_manual')));
    await tester.pumpAndSettle();
    expect(outcomes.single, isA<ManualEntry>());
  });

  testWidgets('permissão bloqueada mostra atalho para Configurações', (
    tester,
  ) async {
    final gateway = FakeCameraGateway(CameraAccess.permanentlyDenied);
    await open(tester, gateway);

    await tester.tap(find.byKey(const Key('scan_settings')));
    await tester.pump();
    expect(gateway.settingsOpened, 1);
  });

  testWidgets('permissão concedida mostra a câmera e devolve o ISBN lido', (
    tester,
  ) async {
    await open(tester, FakeCameraGateway(CameraAccess.granted));

    expect(find.byKey(const Key('fake_camera')), findsOneWidget);
    expect(find.textContaining('As imagens não são gravadas'), findsOneWidget);
    await tester.tap(find.byKey(const Key('fake_camera')));
    await tester.pumpAndSettle();
    expect(outcomes.single, isA<ScannedIsbn>());
    expect((outcomes.single as ScannedIsbn).isbn, '9788535914849');
  });
}
