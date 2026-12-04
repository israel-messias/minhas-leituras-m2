/// Estado observável publicado pelos ViewModels.
///
/// A View escolhe a representação visual apenas pelo tipo do estado,
/// sem conhecer Firestore, HTTP ou plugins nativos.
sealed class ViewState<T> {
  const ViewState();
}

/// Operação em andamento.
class LoadingState<T> extends ViewState<T> {
  const LoadingState();
}

/// Dados disponíveis. [origin] informa se vieram do servidor ou do cache.
class SuccessState<T> extends ViewState<T> {
  const SuccessState(
    this.data, {
    this.origin = DataOrigin.remote,
    this.savedAt,
  });

  final T data;
  final DataOrigin origin;

  /// Momento em que o cache foi gravado (somente quando [origin] é cache).
  final DateTime? savedAt;
}

/// Consulta concluída sem itens.
class EmptyState<T> extends ViewState<T> {
  const EmptyState({this.origin = DataOrigin.remote, this.savedAt});

  final DataOrigin origin;
  final DateTime? savedAt;
}

/// Falha recuperável com mensagem segura para o usuário.
class ErrorState<T> extends ViewState<T> {
  const ErrorState(this.message);

  final String message;
}

/// Origem dos dados exibidos.
enum DataOrigin { remote, cache }
