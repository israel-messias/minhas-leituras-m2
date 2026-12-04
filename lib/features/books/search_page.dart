import 'package:flutter/material.dart';

import '../../core/view_state.dart';
import 'book_info.dart';
import 'search_view_model.dart';

/// View da busca na Open Library.
class SearchPage extends StatefulWidget {
  const SearchPage({
    super.key,
    required this.viewModel,
    required this.onAdd,
    this.offline = false,
  });

  final SearchViewModel viewModel;

  /// Adiciona o livro à lista; devolve mensagem de erro ou `null`.
  final Future<String?> Function(BookInfo book) onAdd;
  final bool offline;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _query = TextEditingController();
  final Set<String> _added = {};

  @override
  void dispose() {
    _query.dispose();
    widget.viewModel.dispose();
    super.dispose();
  }

  Future<void> _add(BookInfo book) async {
    final error = await widget.onAdd(book);
    if (!mounted) return;
    if (error == null) setState(() => _added.add(book.title));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(error ?? '"${book.title}" adicionado à sua lista'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buscar livro')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              key: const Key('search_field'),
              controller: _query,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Título ou autor',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  key: const Key('search_submit'),
                  tooltip: 'Buscar',
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: () => widget.viewModel.search(_query.text),
                ),
              ),
              onSubmitted: widget.viewModel.search,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'Fonte: Open Library (openlibrary.org)',
              style: TextStyle(fontSize: 12),
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: widget.viewModel,
              builder: (context, _) => _results(widget.viewModel.state),
            ),
          ),
        ],
      ),
    );
  }

  Widget _results(ViewState<List<BookInfo>>? state) {
    return switch (state) {
      null => const Center(child: Text('Busque por título ou autor.')),
      LoadingState() => const Center(
        key: Key('search_loading'),
        child: CircularProgressIndicator(),
      ),
      EmptyState() => const Center(
        key: Key('search_empty'),
        child: Text('Nenhum livro encontrado.'),
      ),
      ErrorState(:final message) => Center(
        key: const Key('search_error'),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('search_retry'),
                onPressed: widget.viewModel.retry,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      ),
      SuccessState(:final data) => ListView.builder(
        key: const Key('search_results'),
        itemCount: data.length,
        itemBuilder: (context, i) {
          final b = data[i];
          final added = _added.contains(b.title);
          final year = b.firstPublishYear == null
              ? ''
              : ' • ${b.firstPublishYear}';
          return ListTile(
            title: Text(b.title),
            subtitle: Text('${b.authorLine}$year'),
            trailing: IconButton(
              key: Key('add_${b.title}'),
              tooltip: 'Adicionar à lista',
              icon: Icon(added ? Icons.check : Icons.playlist_add),
              onPressed: added || widget.offline ? null : () => _add(b),
            ),
          );
        },
      ),
    };
  }
}
