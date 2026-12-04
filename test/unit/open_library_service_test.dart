import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minhas_leituras/core/failures.dart';
import 'package:minhas_leituras/features/books/open_library_service.dart';

void main() {
  OpenLibraryService serviceWith(MockClientHandler handler) =>
      OpenLibraryService(
        client: MockClient(handler),
        timeout: const Duration(milliseconds: 200),
      );

  test('converte docs em BookInfo e descarta item sem título', () async {
    late Uri requested;
    final service = serviceWith((req) async {
      requested = req.url;
      return http.Response(
        jsonEncode({
          'docs': [
            {
              'title': 'Dom Casmurro',
              'author_name': ['Machado de Assis'],
              'first_publish_year': 1899,
              'isbn': ['8572326972', '9788572326972'],
              'cover_i': 123,
            },
            {
              'author_name': ['Sem título'],
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final books = await service.search('  dom casmurro ');
    expect(requested.path, '/search.json');
    expect(requested.queryParameters['q'], 'dom casmurro');
    expect(books, hasLength(1));
    expect(books.single.title, 'Dom Casmurro');
    expect(books.single.authorLine, 'Machado de Assis');
    expect(books.single.isbn, '9788572326972');
    expect(books.single.firstPublishYear, 1899);
  });

  test('HTTP 503 vira AppFailure do tipo server', () async {
    final service = serviceWith(
      (_) async => http.Response('indisponível', 503),
    );
    await expectLater(
      service.search('qualquer'),
      throwsA(
        isA<AppFailure>()
            .having((f) => f.kind, 'kind', FailureKind.server)
            .having((f) => f.message, 'message', contains('503')),
      ),
    );
  });

  test('JSON inválido vira AppFailure invalidData', () async {
    final service = serviceWith((_) async => http.Response('<html>', 200));
    await expectLater(
      service.search('abc'),
      throwsA(
        isA<AppFailure>().having(
          (f) => f.kind,
          'kind',
          FailureKind.invalidData,
        ),
      ),
    );
  });

  test('timeout vira AppFailure timeout', () async {
    final service = serviceWith((_) => Completer<http.Response>().future);
    await expectLater(
      service.search('abc'),
      throwsA(
        isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.timeout),
      ),
    );
  });

  test('falha de rede vira AppFailure network', () async {
    final service = serviceWith(
      (_) async => throw http.ClientException('offline'),
    );
    await expectLater(
      service.search('abc'),
      throwsA(
        isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.network),
      ),
    );
  });
}
