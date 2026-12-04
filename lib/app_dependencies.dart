import 'features/auth/auth_service.dart';
import 'features/books/open_library_service.dart';
import 'features/readings/readings_repository.dart';
import 'features/scanner/camera_permission_gateway.dart';
import 'features/scanner/mobile_scanner_view.dart';

/// Composição das dependências. Produção, testes de widget e integração
/// montam instâncias diferentes sem alterar as Views.
class AppDependencies {
  const AppDependencies({
    required this.auth,
    required this.readings,
    required this.books,
    required this.cameraPermission,
    required this.scannerView,
  });

  final AuthService auth;
  final ReadingsRepository readings;
  final OpenLibraryService books;
  final CameraPermissionGateway cameraPermission;
  final ScannerViewBuilder scannerView;
}
