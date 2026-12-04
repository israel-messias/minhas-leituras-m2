import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:minhas_leituras/app_dependencies.dart';
import 'package:minhas_leituras/core/failures.dart';
import 'package:minhas_leituras/features/auth/auth_service.dart';
import 'package:minhas_leituras/features/books/open_library_service.dart';
import 'package:minhas_leituras/features/readings/reading.dart';
import 'package:minhas_leituras/features/readings/readings_local_cache.dart';
import 'package:minhas_leituras/features/readings/readings_remote_source.dart';
import 'package:minhas_leituras/features/readings/readings_repository.dart';
import 'package:minhas_leituras/features/scanner/camera_permission_gateway.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Autenticação em memória; nenhum teste rápido acessa o Firebase.
class FakeAuthService implements AuthService {
  FakeAuthService({AppUser? initialUser}) : _user = initialUser;

  final _controller = StreamController<AppUser?>.broadcast();
  AppUser? _user;
  String password = 'segredo123';
  int signOutCalls = 0;

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  Future<void> signIn(String email, String password) async {
    if (password != this.password) {
      throw const AppFailure(
        'E-mail ou senha incorretos.',
        kind: FailureKind.auth,
      );
    }
    _user = AppUser(uid: 'uid-${email.hashCode}', email: email);
    _controller.add(_user);
  }

  @override
  Future<void> signUp(String email, String password) => signIn(email, password);

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _user = null;
    _controller.add(null);
  }
}

/// Fonte remota em memória que pode simular ausência de rede ou atraso.
class FakeRemoteSource implements ReadingsRemoteSource {
  final Map<String, Reading> docs = {};
  bool offline = false;
  Completer<void>? gate;
  int _next = 1;

  Future<void> _check() async {
    final g = gate;
    if (g != null) await g.future;
    if (offline) throw Exception('unavailable');
  }

  @override
  Future<List<Reading>> fetchAll(String uid) async {
    await _check();
    return docs.values.where((r) => r.ownerId == uid).toList();
  }

  @override
  Future<Reading> create(Reading draft) async {
    await _check();
    final r = Reading(
      id: 'doc${_next++}',
      ownerId: draft.ownerId,
      title: draft.title,
      author: draft.author,
      isbn: draft.isbn,
      status: draft.status,
      updatedAt: DateTime(2026, 12, 1),
    );
    docs[r.id] = r;
    return r;
  }

  @override
  Future<void> update(Reading reading) async {
    await _check();
    docs[reading.id] = reading;
  }

  @override
  Future<void> delete(String id) async {
    await _check();
    docs.remove(id);
  }
}

class FakeCameraGateway implements CameraPermissionGateway {
  FakeCameraGateway(this.result);

  CameraAccess result;
  int requests = 0;
  int settingsOpened = 0;

  @override
  Future<CameraAccess> request() async {
    requests++;
    return result;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;
}

Future<ReadingsRepository> buildRepository(
  FakeRemoteSource remote, {
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  return ReadingsRepository(
    remote: remote,
    cache: ReadingsLocalCache(p),
    clock: () => DateTime(2026, 12, 4, 14, 32),
  );
}

Future<AppDependencies> buildFakeDependencies({
  required FakeAuthService auth,
  required FakeRemoteSource remote,
  CameraPermissionGateway? camera,
  OpenLibraryService? books,
}) async {
  return AppDependencies(
    auth: auth,
    readings: await buildRepository(remote),
    books: books ?? OpenLibraryService(),
    cameraPermission: camera ?? FakeCameraGateway(CameraAccess.denied),
    scannerView: (context, onCode) => const SizedBox.shrink(),
  );
}
