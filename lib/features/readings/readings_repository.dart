import 'dart:async';

import '../../core/failures.dart';
import '../../core/view_state.dart';
import 'reading.dart';
import 'readings_local_cache.dart';
import 'readings_remote_source.dart';

/// Resultado da consulta com a origem sinalizada.
class ReadingsResult {
  const ReadingsResult(this.items, this.origin, {this.savedAt});

  final List<Reading> items;
  final DataOrigin origin;
  final DateTime? savedAt;
}

/// Repository: coordena Firestore (fonte da verdade) e cache local.
///
/// Leitura: tenta o servidor com timeout; em sucesso grava o cache; em
/// falha devolve o cache com `origin = cache`. Sem cache, lança [AppFailure].
/// Escrita: somente online (estratégia offline somente leitura).
class ReadingsRepository {
  ReadingsRepository({
    required ReadingsRemoteSource remote,
    required ReadingsLocalCache cache,
    this.timeout = const Duration(seconds: 8),
    DateTime Function()? clock,
  }) : _remote = remote,
       _cache = cache,
       _clock = clock ?? DateTime.now;

  final ReadingsRemoteSource _remote;
  final ReadingsLocalCache _cache;
  final Duration timeout;
  final DateTime Function() _clock;

  Future<ReadingsResult> fetch(String uid) async {
    try {
      final items = await _remote.fetchAll(uid).timeout(timeout);
      final now = _clock();
      await _cache.save(uid, items, now);
      return ReadingsResult(items, DataOrigin.remote);
    } catch (_) {
      final cached = _cache.load(uid);
      if (cached != null) {
        return ReadingsResult(
          cached.items,
          DataOrigin.cache,
          savedAt: cached.savedAt,
        );
      }
      throw const AppFailure(
        'Sem conexão e nenhum dado salvo neste aparelho.',
        kind: FailureKind.network,
      );
    }
  }

  Future<Reading> create(Reading draft) => _guard(() => _remote.create(draft));

  Future<void> update(Reading reading) => _guard(() => _remote.update(reading));

  Future<void> delete(String id) => _guard(() => _remote.delete(id));

  /// Remove os dados locais do usuário (chamado no logout).
  Future<void> clearLocal(String uid) => _cache.clear(uid);

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(timeout);
    } on TimeoutException {
      throw const AppFailure(
        'O servidor não respondeu. A alteração não foi salva.',
        kind: FailureKind.timeout,
      );
    } catch (_) {
      throw const AppFailure(
        'Não foi possível salvar. Verifique a conexão.',
        kind: FailureKind.server,
      );
    }
  }
}
