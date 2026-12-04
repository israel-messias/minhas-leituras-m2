import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/failures.dart';
import 'book_info.dart';

/// Service do serviço Web: consulta a API pública da Open Library
/// (https://openlibrary.org/dev/docs/api/search), sem chave.
///
/// Converte o JSON em [BookInfo] e transforma status inesperado, timeout,
/// falha de rede e resposta inválida em [AppFailure].
class OpenLibraryService {
  OpenLibraryService({
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
    this.baseUrl = 'https://openlibrary.org',
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;
  final String baseUrl;

  static const _fields = 'title,author_name,first_publish_year,isbn,cover_i';

  /// Busca por título ou autor.
  Future<List<BookInfo>> search(String query) {
    final uri = Uri.parse('$baseUrl/search.json').replace(
      queryParameters: {'q': query.trim(), 'limit': '15', 'fields': _fields},
    );
    return _get(uri);
  }

  /// Busca por ISBN (usado após a leitura do código de barras).
  Future<BookInfo?> findByIsbn(String isbn) async {
    final uri = Uri.parse('$baseUrl/search.json').replace(
      queryParameters: {'isbn': isbn.trim(), 'limit': '1', 'fields': _fields},
    );
    final books = await _get(uri);
    return books.isEmpty ? null : books.first;
  }

  Future<List<BookInfo>> _get(Uri uri) async {
    final http.Response response;
    try {
      response = await _client
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(timeout);
    } on TimeoutException {
      throw const AppFailure(
        'A Open Library demorou para responder. Tente novamente.',
        kind: FailureKind.timeout,
      );
    } on http.ClientException {
      throw const AppFailure(
        'Sem conexão com a Open Library.',
        kind: FailureKind.network,
      );
    } catch (_) {
      throw const AppFailure(
        'Sem conexão com a Open Library.',
        kind: FailureKind.network,
      );
    }

    if (response.statusCode != 200) {
      throw AppFailure(
        'Busca indisponível no momento (HTTP ${response.statusCode}).',
        kind: FailureKind.server,
      );
    }

    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is! Map<String, dynamic> || body['docs'] is! List) {
        throw const FormatException('Campo docs ausente');
      }
      final docs = (body['docs'] as List).whereType<Map<String, dynamic>>();
      final books = <BookInfo>[];
      for (final doc in docs) {
        try {
          books.add(BookInfo.fromOpenLibraryDoc(doc));
        } on FormatException {
          // Item individual inválido é descartado; os demais continuam.
        }
      }
      return books;
    } on FormatException {
      throw const AppFailure(
        'Resposta inválida da Open Library.',
        kind: FailureKind.invalidData,
      );
    }
  }
}
