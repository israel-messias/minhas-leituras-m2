/// Situação de leitura de um livro.
enum ReadingStatus {
  wantToRead('quero_ler', 'Quero ler'),
  reading('lendo', 'Lendo'),
  finished('lido', 'Lido');

  const ReadingStatus(this.code, this.label);

  final String code;
  final String label;

  static ReadingStatus fromCode(Object? code) =>
      ReadingStatus.values.firstWhere(
        (s) => s.code == code,
        orElse: () => ReadingStatus.wantToRead,
      );
}

/// Documento da coleção `readings` no Firestore, sempre associado ao UID
/// do dono no campo `ownerId`.
class Reading {
  const Reading({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.author,
    this.isbn,
    this.status = ReadingStatus.wantToRead,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String title;
  final String author;
  final String? isbn;
  final ReadingStatus status;
  final DateTime? updatedAt;

  Reading copyWith({
    String? id,
    String? title,
    String? author,
    String? isbn,
    ReadingStatus? status,
  }) {
    return Reading(
      id: id ?? this.id,
      ownerId: ownerId,
      title: title ?? this.title,
      author: author ?? this.author,
      isbn: isbn ?? this.isbn,
      status: status ?? this.status,
      updatedAt: updatedAt,
    );
  }

  /// Campos gravados no Firestore e no cache local (sem o id).
  Map<String, Object?> toMap() => {
    'ownerId': ownerId,
    'title': title,
    'author': author,
    'isbn': isbn,
    'status': status.code,
    'updatedAtMs': updatedAt?.millisecondsSinceEpoch,
  };

  factory Reading.fromMap(String id, Map<String, dynamic> map) {
    final ms = map['updatedAtMs'];
    return Reading(
      id: id,
      ownerId: map['ownerId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      author: map['author'] as String? ?? '',
      isbn: map['isbn'] as String?,
      status: ReadingStatus.fromCode(map['status']),
      updatedAt: ms is int ? DateTime.fromMillisecondsSinceEpoch(ms) : null,
    );
  }
}
