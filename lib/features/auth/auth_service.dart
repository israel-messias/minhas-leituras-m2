import 'package:firebase_auth/firebase_auth.dart';

import '../../core/failures.dart';

/// Usuário autenticado, sem expor tipos do SDK à interface.
class AppUser {
  const AppUser({required this.uid, this.email});

  final String uid;
  final String? email;
}

/// Contrato de autenticação (fakes nos testes).
abstract class AuthService {
  Stream<AppUser?> authStateChanges();
  Future<void> signIn(String email, String password);
  Future<void> signUp(String email, String password);
  Future<void> signOut();
}

/// Service do Firebase Authentication (e-mail e senha). A sessão é
/// persistida pelo SDK e restaurada ao reabrir o app.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService(this._auth);

  final FirebaseAuth _auth;

  @override
  Stream<AppUser?> authStateChanges() => _auth.authStateChanges().map(
    (u) => u == null ? null : AppUser(uid: u.uid, email: u.email),
  );

  @override
  Future<void> signIn(String email, String password) => _wrap(
    () => _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
  );

  @override
  Future<void> signUp(String email, String password) => _wrap(
    () => _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
  );

  @override
  Future<void> signOut() => _auth.signOut();

  Future<void> _wrap(Future<Object?> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AppFailure(messageFor(e.code), kind: FailureKind.auth);
    } catch (_) {
      throw const AppFailure(
        'Não foi possível autenticar. Verifique a conexão.',
        kind: FailureKind.network,
      );
    }
  }

  /// Mensagens seguras: não revelam se o e-mail existe.
  static String messageFor(String code) => switch (code) {
    'invalid-email' => 'E-mail inválido.',
    'weak-password' => 'A senha precisa ter ao menos 6 caracteres.',
    'email-already-in-use' => 'Não foi possível criar a conta com este e-mail.',
    'network-request-failed' => 'Sem conexão. Tente novamente.',
    'too-many-requests' => 'Muitas tentativas. Aguarde e tente novamente.',
    _ => 'E-mail ou senha incorretos.',
  };
}
