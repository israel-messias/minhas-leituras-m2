import 'package:flutter/material.dart';

import 'mobile_scanner_view.dart';
import 'scanner_view_model.dart';

/// Resultado devolvido pela tela de leitura.
sealed class ScanOutcome {
  const ScanOutcome();
}

class ScannedIsbn extends ScanOutcome {
  const ScannedIsbn(this.isbn);
  final String isbn;
}

/// O usuário escolheu digitar o ISBN (alternativa sem câmera).
class ManualEntry extends ScanOutcome {
  const ManualEntry();
}

/// Leitura de ISBN pela câmera, com alternativa quando o acesso é negado
/// ou a câmera não está disponível.
class ScanPage extends StatefulWidget {
  const ScanPage({
    super.key,
    required this.viewModel,
    required this.scannerView,
  });

  final ScannerViewModel viewModel;
  final ScannerViewBuilder scannerView;

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> with WidgetsBindingObserver {
  bool _waitingSettings = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.viewModel.requestAccess();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.viewModel.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Ao voltar das Configurações, verifica a permissão de novo.
    if (state == AppLifecycleState.resumed && _waitingSettings) {
      _waitingSettings = false;
      widget.viewModel.requestAccess();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ler ISBN')),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final vm = widget.viewModel;
          return switch (vm.phase) {
            ScannerPhase.requesting => const Center(
              child: CircularProgressIndicator(),
            ),
            ScannerPhase.scanning => Stack(
              children: [
                Positioned.fill(
                  child: widget.scannerView(
                    context,
                    (code) => Navigator.of(context).pop(ScannedIsbn(code)),
                  ),
                ),
                const Positioned(
                  left: 16,
                  right: 16,
                  bottom: 24,
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'Aponte para o código de barras do livro. '
                        'As imagens não são gravadas; só o número do ISBN é usado.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            _ => _Fallback(
              phase: vm.phase,
              onManual: () => Navigator.of(context).pop(const ManualEntry()),
              onRetry: vm.requestAccess,
              onSettings: () {
                _waitingSettings = true;
                vm.openSettings();
              },
            ),
          };
        },
      ),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({
    required this.phase,
    required this.onManual,
    required this.onRetry,
    required this.onSettings,
  });

  final ScannerPhase phase;
  final VoidCallback onManual;
  final VoidCallback onRetry;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final text = switch (phase) {
      ScannerPhase.permanentlyDenied => 'O acesso à câmera foi bloqueado. Você pode liberar nas Configurações ou digitar o ISBN.',
      ScannerPhase.unavailable =>
        'A câmera não está disponível neste aparelho. Digite o ISBN.',
      _ => 'Sem acesso à câmera, não é possível ler o código de barras. Digite o ISBN.',
    };
    return Center(
      key: const Key('scan_fallback'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.no_photography_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('scan_manual'),
              onPressed: onManual,
              icon: const Icon(Icons.keyboard),
              label: const Text('Digitar ISBN'),
            ),
            const SizedBox(height: 8),
            if (phase == ScannerPhase.permanentlyDenied)
              OutlinedButton.icon(
                key: const Key('scan_settings'),
                onPressed: onSettings,
                icon: const Icon(Icons.settings),
                label: const Text('Abrir Configurações'),
              )
            else if (phase == ScannerPhase.denied)
              OutlinedButton.icon(
                key: const Key('scan_retry'),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Permitir câmera'),
              ),
          ],
        ),
      ),
    );
  }
}
