import 'package:flutter/foundation.dart';

import '../../core/failures.dart';
import '../../core/view_state.dart';
import 'reading.dart';
import 'readings_repository.dart';

/// ViewModel da lista de leituras do usuário autenticado.
///
/// Transições: Loading -> Success | Empty | Error; Error -> (retry) Loading.
/// Quando a origem é o cache, a lista fica em modo somente leitura.
class ReadingsViewModel extends ChangeNotifier {
  ReadingsViewModel({required this.uid, required ReadingsRepository repository})
    : _repository = repository;

  final String uid;
  final ReadingsRepository _repository;

  ViewState<List<Reading>> _state = const LoadingState();
  bool _saving = false;

  ViewState<List<Reading>> get state => _state;
  bool get saving => _saving;

  /// Verdadeiro quando os dados exibidos vieram do cache local.
  bool get isOffline => switch (_state) {
    SuccessState(:final origin) => origin == DataOrigin.cache,
    EmptyState(:final origin) => origin == DataOrigin.cache,
    _ => false,
  };

  DateTime? get cacheSavedAt => switch (_state) {
    SuccessState(:final savedAt) => savedAt,
    EmptyState(:final savedAt) => savedAt,
    _ => null,
  };

  Future<void> load() async {
    _state = const LoadingState();
    notifyListeners();
    try {
      final result = await _repository.fetch(uid);
      _state = result.items.isEmpty
          ? EmptyState(origin: result.origin, savedAt: result.savedAt)
          : SuccessState(
              result.items,
              origin: result.origin,
              savedAt: result.savedAt,
            );
    } on AppFailure catch (f) {
      _state = ErrorState(f.message);
    }
    notifyListeners();
  }

  /// Cria uma leitura do usuário atual. Retorna `null` em sucesso ou a
  /// mensagem de erro.
  Future<String?> add({
    required String title,
    required String author,
    String? isbn,
    ReadingStatus status = ReadingStatus.wantToRead,
  }) {
    final draft = Reading(
      id: '',
      ownerId: uid,
      title: title.trim(),
      author: author.trim().isEmpty ? 'Autor desconhecido' : author.trim(),
      isbn: (isbn == null || isbn.trim().isEmpty) ? null : isbn.trim(),
      status: status,
    );
    return _write(() => _repository.create(draft));
  }

  Future<String?> edit(Reading reading) =>
      _write(() => _repository.update(reading));

  Future<String?> remove(String id) => _write(() => _repository.delete(id));

  Future<String?> _write(Future<Object?> Function() action) async {
    if (isOffline) return 'Você está offline. Conecte-se para alterar a lista.';
    _saving = true;
    notifyListeners();
    try {
      await action();
      _saving = false;
      await load();
      return null;
    } on AppFailure catch (f) {
      _saving = false;
      notifyListeners();
      return f.message;
    }
  }
}
