import 'package:cloud_firestore/cloud_firestore.dart';

import 'reading.dart';

/// Contrato da fonte remota. Permite substituir o Firestore por fakes nos
/// testes de unidade e de widget.
abstract class ReadingsRemoteSource {
  Future<List<Reading>> fetchAll(String uid);
  Future<Reading> create(Reading draft);
  Future<void> update(Reading reading);
  Future<void> delete(String id);
}

/// Service do Firestore: coleção `readings`, documentos com `ownerId`.
/// A autorização é garantida por `firestore.rules`; o filtro por `ownerId`
/// apenas delimita a consulta.
class FirestoreReadingsSource implements ReadingsRemoteSource {
  FirestoreReadingsSource(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('readings');

  @override
  Future<List<Reading>> fetchAll(String uid) async {
    final snap = await _col
        .where('ownerId', isEqualTo: uid)
        .get(const GetOptions(source: Source.server));
    final items = snap.docs
        .map((d) => Reading.fromMap(d.id, d.data()))
        .toList();
    items.sort(
      (a, b) =>
          (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)),
    );
    return items;
  }

  @override
  Future<Reading> create(Reading draft) async {
    final now = DateTime.now();
    final doc = _col.doc();
    final reading = Reading(
      id: doc.id,
      ownerId: draft.ownerId,
      title: draft.title,
      author: draft.author,
      isbn: draft.isbn,
      status: draft.status,
      updatedAt: now,
    );
    await doc.set(reading.toMap());
    return reading;
  }

  @override
  Future<void> update(Reading reading) async {
    final data = reading.toMap()
      ..['updatedAtMs'] = DateTime.now().millisecondsSinceEpoch;
    await _col.doc(reading.id).update(data);
  }

  @override
  Future<void> delete(String id) => _col.doc(id).delete();
}
