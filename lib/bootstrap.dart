import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'app_dependencies.dart';
import 'features/auth/auth_service.dart';
import 'features/books/open_library_service.dart';
import 'features/readings/readings_local_cache.dart';
import 'features/readings/readings_remote_source.dart';
import 'features/readings/readings_repository.dart';
import 'features/scanner/camera_permission_gateway.dart';
import 'features/scanner/mobile_scanner_view.dart';
import 'firebase_options.dart';

/// Ativado com `--dart-define=USE_FIREBASE_EMULATOR=true` (testes de
/// integração). O release usa o projeto Firebase real.
const useFirebaseEmulator = bool.fromEnvironment('USE_FIREBASE_EMULATOR');
const firebaseEmulatorHost = String.fromEnvironment(
  'FIREBASE_EMULATOR_HOST',
  defaultValue: '10.0.2.2',
);

bool _firebaseReady = false;

Future<void> initFirebase() async {
  if (_firebaseReady) return;
  await Firebase.initializeApp(options: DefaultFirebaseOptions.android);
  // O cache offline é responsabilidade do app (ReadingsLocalCache).
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: false,
  );
  if (useFirebaseEmulator) {
    FirebaseFirestore.instance.useFirestoreEmulator(firebaseEmulatorHost, 8080);
    await FirebaseAuth.instance.useAuthEmulator(firebaseEmulatorHost, 9099);
  }
  _firebaseReady = true;
}

/// Monta as dependências reais. Parâmetros opcionais permitem que o teste
/// de integração troque somente as bordas externas (HTTP, câmera) ou
/// envolva a fonte remota para simular perda de rede.
Future<AppDependencies> buildDependencies({
  http.Client? httpClient,
  ReadingsRemoteSource Function(ReadingsRemoteSource real)? wrapRemote,
  CameraPermissionGateway? cameraPermission,
  ScannerViewBuilder? scannerView,
}) async {
  await initFirebase();
  final prefs = await SharedPreferences.getInstance();
  final ReadingsRemoteSource firestore = FirestoreReadingsSource(
    FirebaseFirestore.instance,
  );
  final remote = wrapRemote == null ? firestore : wrapRemote(firestore);
  return AppDependencies(
    auth: FirebaseAuthService(FirebaseAuth.instance),
    readings: ReadingsRepository(
      remote: remote,
      cache: ReadingsLocalCache(prefs),
    ),
    books: OpenLibraryService(client: httpClient),
    cameraPermission: cameraPermission ?? PermissionHandlerGateway(),
    scannerView: scannerView ?? buildMobileScannerView,
  );
}
