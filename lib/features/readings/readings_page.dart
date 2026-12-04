import 'package:flutter/material.dart';

import '../../app_dependencies.dart';
import '../../core/view_state.dart';
import '../auth/session_view_model.dart';
import '../books/search_page.dart';
import '../books/search_view_model.dart';
import 'reading.dart';
import 'reading_form_page.dart';
import 'readings_view_model.dart';

/// Tela protegida com a lista do usuário autenticado.
class ReadingsPage extends StatefulWidget {
  const ReadingsPage({super.key, required this.session, required this.deps});

  final SessionViewModel session;
  final AppDependencies deps;

  @override
  State<ReadingsPage> createState() => _ReadingsPageState();
}

class _ReadingsPageState extends State<ReadingsPage> {
  late final ReadingsViewModel _vm = ReadingsViewModel(
    uid: widget.session.user!.uid,
    repository: widget.deps.readings,
  );

  @override
  void initState() {
    super.initState();
    _vm.load();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  void _show(String? error, String success) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? success)));
  }

  Future<void> _openForm([Reading? initial]) async {
    final result = await Navigator.of(context).push<ReadingFormResult>(
      MaterialPageRoute(
        builder: (_) => ReadingFormPage(
          initial: initial,
          cameraPermission: widget.deps.cameraPermission,
          scannerView: widget.deps.scannerView,
        ),
      ),
    );
    if (result == null) return;
    if (initial == null) {
      final error = await _vm.add(
        title: result.title,
        author: result.author,
        isbn: result.isbn,
        status: result.status,
      );
      _show(error, 'Leitura adicionada');
    } else {
      final error = await _vm.edit(
        initial.copyWith(
          title: result.title,
          author: result.author,
          isbn: result.isbn,
          status: result.status,
        ),
      );
      _show(error, 'Leitura atualizada');
    }
  }

  Future<void> _openSearch() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SearchPage(
          viewModel: SearchViewModel(widget.deps.books),
          offline: _vm.isOffline,
          onAdd: (book) => _vm.add(
            title: book.title,
            author: book.authorLine,
            isbn: book.isbn,
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Reading r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir leitura?'),
        content: Text('"${r.title}" será removida da sua lista.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirm_delete'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final error = await _vm.remove(r.id);
    _show(error, 'Leitura removida');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final offline = _vm.isOffline;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Minhas leituras'),
            actions: [
              IconButton(
                key: const Key('open_search'),
                tooltip: 'Buscar livro',
                icon: const Icon(Icons.search),
                onPressed: _openSearch,
              ),
              IconButton(
                key: const Key('refresh'),
                tooltip: 'Atualizar',
                icon: const Icon(Icons.refresh),
                onPressed: _vm.load,
              ),
              IconButton(
                key: const Key('logout'),
                tooltip: 'Sair',
                icon: const Icon(Icons.logout),
                onPressed: widget.session.signOut,
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('add_reading'),
            onPressed: offline || _vm.saving ? null : () => _openForm(),
            icon: const Icon(Icons.add),
            label: const Text('Adicionar'),
          ),
          body: Column(
            children: [
              if (offline) _OfflineBanner(savedAt: _vm.cacheSavedAt),
              if (_vm.saving) const LinearProgressIndicator(),
              Expanded(child: _body()),
            ],
          ),
        );
      },
    );
  }

  Widget _body() {
    return switch (_vm.state) {
      LoadingState() => const Center(
        key: Key('readings_loading'),
        child: CircularProgressIndicator(),
      ),
      ErrorState(:final message) => _Message(
        key: const Key('readings_error'),
        icon: Icons.cloud_off,
        text: message,
        action: FilledButton.icon(
          key: const Key('retry'),
          onPressed: _vm.load,
          icon: const Icon(Icons.refresh),
          label: const Text('Tentar novamente'),
        ),
      ),
      EmptyState() => RefreshIndicator(
        onRefresh: _vm.load,
        child: ListView(
          children: const [
            SizedBox(height: 120),
            _Message(
              key: Key('readings_empty'),
              icon: Icons.auto_stories_outlined,
              text: 'Sua lista está vazia.\nBusque um livro ou toque em Adicionar.',
            ),
          ],
        ),
      ),
      SuccessState(:final data) => RefreshIndicator(
        onRefresh: _vm.load,
        child: ListView.separated(
          key: const Key('readings_list'),
          padding: const EdgeInsets.only(bottom: 96),
          itemCount: data.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final r = data[i];
            return ListTile(
              key: Key('reading_${r.title}'),
              leading: CircleAvatar(child: Icon(_iconFor(r.status))),
              title: Text(r.title),
              subtitle: Text('${r.author} • ${r.status.label}'),
              onTap: _vm.isOffline ? null : () => _openForm(r),
              trailing: IconButton(
                key: Key('delete_${r.title}'),
                tooltip: 'Excluir',
                icon: const Icon(Icons.delete_outline),
                onPressed: _vm.isOffline ? null : () => _confirmDelete(r),
              ),
            );
          },
        ),
      ),
    };
  }

  static IconData _iconFor(ReadingStatus s) => switch (s) {
    ReadingStatus.wantToRead => Icons.bookmark_border,
    ReadingStatus.reading => Icons.chrome_reader_mode_outlined,
    ReadingStatus.finished => Icons.check_circle_outline,
  };
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.savedAt});

  final DateTime? savedAt;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = savedAt;
    final hour = t == null
        ? '--:--'
        : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    return Container(
      key: const Key('offline_banner'),
      width: double.infinity,
      color: scheme.tertiaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(Icons.wifi_off, color: scheme.onTertiaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Offline — dados salvos às $hour. Somente leitura.',
              style: TextStyle(color: scheme.onTertiaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    super.key,
    required this.icon,
    required this.text,
    this.action,
  });

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
