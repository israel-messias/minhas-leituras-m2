// ignore_for_file: avoid_print
// Verificação do serviço Web real (Open Library), sem Flutter:
//   dart run tool/api_smoke.dart
// 1) busca real convertida em BookInfo; 2) URL inexistente tratada como falha.
import 'package:minhas_leituras/core/failures.dart';
import 'package:minhas_leituras/features/books/open_library_service.dart';

Future<void> main() async {
  final service = OpenLibraryService();
  final books = await service.search('dom casmurro');
  print(
    'ONLINE: ${books.length} livros convertidos de https://openlibrary.org/search.json',
  );
  for (final b in books.take(3)) {
    print(
      '  - ${b.title} | ${b.authorLine} | ${b.firstPublishYear ?? '-'} | ISBN ${b.isbn ?? '-'}',
    );
  }

  final broken = OpenLibraryService(
    baseUrl: 'https://openlibrary.org/rota-inexistente',
  );
  try {
    await broken.search('dom casmurro');
    print('FALHA NAO DETECTADA');
  } on AppFailure catch (f) {
    print('FALHA TRATADA: kind=${f.kind.name} mensagem="${f.message}"');
  }

  final slow = OpenLibraryService(timeout: const Duration(milliseconds: 1));
  try {
    await slow.search('dom casmurro');
    print('TIMEOUT NAO DETECTADO');
  } on AppFailure catch (f) {
    print('TIMEOUT TRATADO: kind=${f.kind.name} mensagem="${f.message}"');
  }
}
