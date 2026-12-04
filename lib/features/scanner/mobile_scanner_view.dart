import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Constrói a visualização da câmera. A tela recebe esta função por
/// injeção e não importa o plugin diretamente.
typedef ScannerViewBuilder = Widget Function(
  BuildContext context,
  void Function(String code) onCode,
);

/// Adaptador do plugin mobile_scanner, limitado a EAN-13 (ISBN).
/// Os quadros da câmera são processados no aparelho e não são gravados.
Widget buildMobileScannerView(
  BuildContext context,
  void Function(String code) onCode,
) {
  return _IsbnScanner(onCode: onCode);
}

class _IsbnScanner extends StatefulWidget {
  const _IsbnScanner({required this.onCode});

  final void Function(String code) onCode;

  @override
  State<_IsbnScanner> createState() => _IsbnScannerState();
}

class _IsbnScannerState extends State<_IsbnScanner> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.ean13],
  );
  bool _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MobileScanner(
      controller: _controller,
      onDetect: (capture) {
        if (_done) return;
        for (final b in capture.barcodes) {
          final value = b.rawValue;
          if (value != null && RegExp(r'^97[89]\d{10}$').hasMatch(value)) {
            _done = true;
            widget.onCode(value);
            return;
          }
        }
      },
    );
  }
}
