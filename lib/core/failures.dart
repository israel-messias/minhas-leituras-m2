/// Falha de domínio com mensagem que pode ser exibida ao usuário.
///
/// Exceções de SDK (Firebase, HTTP, plugins) são convertidas em [AppFailure]
/// antes de chegar aos ViewModels.
class AppFailure implements Exception {
  const AppFailure(this.message, {this.kind = FailureKind.unknown});

  final String message;
  final FailureKind kind;

  @override
  String toString() => 'AppFailure($kind): $message';
}

enum FailureKind { network, timeout, invalidData, server, auth, unknown }
