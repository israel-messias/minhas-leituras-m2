import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/failures.dart';
import 'auth_service.dart';

enum SessionStatus { unknown, authenticated, unauthenticated }

/// ViewModel da sessão: decide qual tela pode ser exibida e executa
/// login, cadastro e logout.
class SessionViewModel extends ChangeNotifier {
  SessionViewModel(this._auth, {this.onSignedOut}) {
    _sub = _auth.authStateChanges().listen((user) {
      _user = user;
      _status = user == null
          ? SessionStatus.unauthenticated
          : SessionStatus.authenticated;
      notifyListeners();
    });
  }

  final AuthService _auth;

  /// Executado antes do logout (limpa o cache local do usuário).
  final Future<void> Function(String uid)? onSignedOut;
  late final StreamSubscription<AppUser?> _sub;

  SessionStatus _status = SessionStatus.unknown;
  AppUser? _user;
  bool _busy = false;
  String? _error;

  SessionStatus get status => _status;
  AppUser? get user => _user;
  bool get busy => _busy;
  String? get error => _error;

  Future<void> signIn(String email, String password) =>
      _run(() => _auth.signIn(email, password));

  Future<void> signUp(String email, String password) =>
      _run(() => _auth.signUp(email, password));

  Future<void> signOut() async {
    final uid = _user?.uid;
    if (uid != null) await onSignedOut?.call(uid);
    await _auth.signOut();
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<void> _run(Future<void> Function() action) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
    } on AppFailure catch (f) {
      _error = f.message;
    }
    _busy = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
