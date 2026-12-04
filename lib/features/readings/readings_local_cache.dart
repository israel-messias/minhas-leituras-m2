import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'reading.dart';

/// Última lista recebida do servidor, guardada por UID.
class CachedReadings {
  const CachedReadings(this.items, this.savedAt);

  final List<Reading> items;
  final DateTime savedAt;
}

/// Cache local (shared_preferences) da lista de leituras.
///
/// Finalidade: exibir a última lista sincronizada quando não há rede.
/// Invalidação: substituído a cada leitura bem-sucedida do servidor e
/// apagado no logout. Guarda só título, autor, ISBN e situação.
class ReadingsLocalCache {
  ReadingsLocalCache(this._prefs);

  final SharedPreferences _prefs;

  String _key(String uid) => 'readings_cache_v1_$uid';

  Future<void> save(String uid, List<Reading> items, DateTime savedAt) async {
    final payload = jsonEncode({
      'savedAtMs': savedAt.millisecondsSinceEpoch,
      'items': [
        for (final r in items) {'id': r.id, ...r.toMap()},
      ],
    });
    await _prefs.setString(_key(uid), payload);
  }

  CachedReadings? load(String uid) {
    final raw = _prefs.getString(_key(uid));
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final items = (map['items'] as List)
          .cast<Map<String, dynamic>>()
          .map((m) => Reading.fromMap(m['id'] as String, m))
          .toList();
      return CachedReadings(
        items,
        DateTime.fromMillisecondsSinceEpoch(map['savedAtMs'] as int),
      );
    } catch (_) {
      return null; // cache corrompido é ignorado
    }
  }

  Future<void> clear(String uid) => _prefs.remove(_key(uid));
}
