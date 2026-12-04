import 'package:permission_handler/permission_handler.dart';

/// Resultado do pedido de acesso à câmera.
enum CameraAccess { granted, denied, permanentlyDenied, unavailable }

/// Contrato para permissão da câmera (fakes nos testes).
abstract class CameraPermissionGateway {
  Future<CameraAccess> request();
  Future<void> openSettings();
}

/// Implementação com permission_handler.
class PermissionHandlerGateway implements CameraPermissionGateway {
  @override
  Future<CameraAccess> request() async {
    final status = await Permission.camera.request();
    if (status.isGranted || status.isLimited) return CameraAccess.granted;
    if (status.isPermanentlyDenied) return CameraAccess.permanentlyDenied;
    if (status.isRestricted) return CameraAccess.unavailable;
    return CameraAccess.denied;
  }

  @override
  Future<void> openSettings() => openAppSettings();
}
