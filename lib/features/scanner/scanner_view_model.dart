import 'package:flutter/foundation.dart';

import 'camera_permission_gateway.dart';

enum ScannerPhase {
  requesting,
  scanning,
  denied,
  permanentlyDenied,
  unavailable,
}

/// ViewModel da leitura de ISBN pela câmera.
class ScannerViewModel extends ChangeNotifier {
  ScannerViewModel(this._permissions);

  final CameraPermissionGateway _permissions;

  ScannerPhase _phase = ScannerPhase.requesting;
  ScannerPhase get phase => _phase;

  /// Pede a permissão (também usado ao voltar das Configurações).
  Future<void> requestAccess() async {
    _phase = ScannerPhase.requesting;
    notifyListeners();
    final access = await _permissions.request();
    _phase = switch (access) {
      CameraAccess.granted => ScannerPhase.scanning,
      CameraAccess.denied => ScannerPhase.denied,
      CameraAccess.permanentlyDenied => ScannerPhase.permanentlyDenied,
      CameraAccess.unavailable => ScannerPhase.unavailable,
    };
    notifyListeners();
  }

  Future<void> openSettings() => _permissions.openSettings();
}
