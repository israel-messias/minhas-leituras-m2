/// Livro retornado pelo serviço Web (Open Library), já convertido.
class BookInfo {
  const BookInfo({
    required this.title,
    required this.authors,
    this.firstPublishYear,
    this.isbn,
    this.coverId,
  });

  final String title;
  final List<String> authors;
  final int? firstPublishYear;
  final String? isbn;
  final int? coverId;

  String get authorLine =>
      authors.isEmpty ? 'Autor desconhecido' : authors.join(', ');

  /// Converte um item de `docs` da Open Library. Lança [FormatException]
  /// quando o título obrigatório está ausente ou tem tipo inválido.
  factory BookInfo.fromOpenLibraryDoc(Map<String, dynamic> doc) {
    final title = doc['title'];
    if (title is! String || title.trim().isEmpty) {
      throw const FormatException('Documento sem título');
    }
    final rawAuthors = doc['author_name'];
    final authors = rawAuthors is List
        ? rawAuthors.whereType<String>().toList()
        : <String>[];
    final rawIsbn = doc['isbn'];
    String? isbn;
    if (rawIsbn is List) {
      final values = rawIsbn.whereType<String>().toList();
      isbn = values.firstWhere(
        (v) => v.length == 13,
        orElse: () => values.isEmpty ? '' : values.first,
      );
      if (isbn.isEmpty) isbn = null;
    }
    final year = doc['first_publish_year'];
    final cover = doc['cover_i'];
    return BookInfo(
      title: title.trim(),
      authors: authors,
      firstPublishYear: year is int ? year : null,
      isbn: isbn,
      coverId: cover is int ? cover : null,
    );
  }
}
