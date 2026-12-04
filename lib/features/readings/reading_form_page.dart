import 'package:flutter/material.dart';

import '../scanner/camera_permission_gateway.dart';
import '../scanner/mobile_scanner_view.dart';
import '../scanner/scan_page.dart';
import '../scanner/scanner_view_model.dart';
import 'reading.dart';

/// Dados preenchidos no formulário.
class ReadingFormResult {
  const ReadingFormResult({
    required this.title,
    required this.author,
    required this.status,
    this.isbn,
  });

  final String title;
  final String author;
  final String? isbn;
  final ReadingStatus status;
}

/// Formulário de criação e edição. Devolve [ReadingFormResult] para a
/// tela da lista, que delega a gravação ao ViewModel.
class ReadingFormPage extends StatefulWidget {
  const ReadingFormPage({
    super.key,
    this.initial,
    required this.cameraPermission,
    required this.scannerView,
  });

  final Reading? initial;
  final CameraPermissionGateway cameraPermission;
  final ScannerViewBuilder scannerView;

  @override
  State<ReadingFormPage> createState() => _ReadingFormPageState();
}

class _ReadingFormPageState extends State<ReadingFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _author = TextEditingController(text: widget.initial?.author);
  late final _isbn = TextEditingController(text: widget.initial?.isbn);
  final _isbnFocus = FocusNode();
  late ReadingStatus _status =
      widget.initial?.status ?? ReadingStatus.wantToRead;

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _isbn.dispose();
    _isbnFocus.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final outcome = await Navigator.of(context).push<ScanOutcome>(
      MaterialPageRoute(
        builder: (_) => ScanPage(
          viewModel: ScannerViewModel(widget.cameraPermission),
          scannerView: widget.scannerView,
        ),
      ),
    );
    if (!mounted || outcome == null) return;
    switch (outcome) {
      case ScannedIsbn(:final isbn):
        _isbn.text = isbn;
      case ManualEntry():
        _isbnFocus.requestFocus();
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      ReadingFormResult(
        title: _title.text.trim(),
        author: _author.text.trim(),
        isbn: _isbn.text.trim().isEmpty ? null : _isbn.text.trim(),
        status: _status,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.initial != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Editar leitura' : 'Nova leitura')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('form_title'),
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Título',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Informe o título' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('form_author'),
              controller: _author,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Autor',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('form_isbn'),
                    controller: _isbn,
                    focusNode: _isbnFocus,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'ISBN (opcional)',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final value = v?.trim() ?? '';
                      if (value.isEmpty) return null;
                      return RegExp(r'^(\d{10}|\d{13})$').hasMatch(value)
                          ? null
                          : 'ISBN com 10 ou 13 dígitos';
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  key: const Key('form_scan'),
                  tooltip: 'Ler ISBN com a câmera',
                  iconSize: 28,
                  onPressed: _scan,
                  icon: const Icon(Icons.qr_code_scanner),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ReadingStatus>(
              key: const Key('form_status'),
              initialValue: _status,
              decoration: const InputDecoration(
                labelText: 'Situação',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final s in ReadingStatus.values)
                  DropdownMenuItem(value: s, child: Text(s.label)),
              ],
              onChanged: (s) => setState(() => _status = s ?? _status),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('form_save'),
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }
}
