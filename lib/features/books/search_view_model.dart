import 'package:flutter/foundation.dart';

import '../../core/failures.dart';
import '../../core/view_state.dart';
import 'book_info.dart';
import 'open_library_service.dart';

/// ViewModel da busca na Open Library.
///
/// Cada busca recebe um número de requisição; respostas de buscas antigas
/// que chegam depois de uma busca nova são descartadas.
class SearchViewModel extends ChangeNotifier {
  SearchViewModel(this._service);

  final OpenLibraryService _service;

  ViewState<List<BookInfo>>? _state;
  int _requestId = 0;
  String _lastQuery = '';

  /// `null` antes da primeira busca.
  ViewState<List<BookInfo>>? get state => _state;
  String get lastQuery => _lastQuery;

  Future<void> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      _state = const ErrorState('Digite ao menos 2 caracteres.');
      notifyListeners();
      return;
    }
    _lastQuery = trimmed;
    final id = ++_requestId;
    _state = const LoadingState();
    notifyListeners();
    try {
      final books = await _service.search(trimmed);
      if (id != _requestId) return; // resposta obsoleta
      _state = books.isEmpty ? const EmptyState() : SuccessState(books);
    } on AppFailure catch (f) {
      if (id != _requestId) return;
      _state = ErrorState(f.message);
    }
    notifyListeners();
  }

  Future<void> retry() => search(_lastQuery);
}
