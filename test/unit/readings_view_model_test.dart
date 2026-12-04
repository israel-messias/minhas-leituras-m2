import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:minhas_leituras/core/view_state.dart';
import 'package:minhas_leituras/features/readings/reading.dart';
import 'package:minhas_leituras/features/readings/readings_view_model.dart';

import '../support/fakes.dart';

void main() {
  late FakeRemoteSource remote;

  setUp(() => remote = FakeRemoteSource());

  Future<ReadingsViewModel> build() async => ReadingsViewModel(
    uid: 'userA',
    repository: await buildRepository(remote),
  );

  test(
    'load publica Loading e termina em Empty quando não há leituras',
    () async {
      final vm = await build();
      final states = <Type>[];
      vm.addListener(() => states.add(vm.state.runtimeType));
      await vm.load();
      expect(states.first, LoadingState<List<Reading>>);
      expect(vm.state, isA<EmptyState<List<Reading>>>());
      expect(vm.isOffline, isFalse);
    },
  );

  test('erro sem cache vira Error e retry termina em Success', () async {
    final vm = await build();
    remote.offline = true;
    await vm.load();
    expect(vm.state, isA<ErrorState<List<Reading>>>());
    expect((vm.state as ErrorState).message, contains('Sem conexão'));

    remote.offline = false;
    await vm.add(title: 'Dom Casmurro', author: 'Machado de Assis');
    // add é bloqueado só quando a origem é cache; aqui o estado era erro.
    expect(vm.state, isA<SuccessState<List<Reading>>>());
    await vm.load();
    final data = (vm.state as SuccessState<List<Reading>>).data;
    expect(data.single.title, 'Dom Casmurro');
    expect(data.single.ownerId, 'userA');
  });

  test('sem rede, usa o cache, sinaliza origem e bloqueia escrita', () async {
    final vm = await build();
    await vm.add(title: 'Vidas Secas', author: 'Graciliano Ramos');
    remote.offline = true;
    await vm.load();

    expect(vm.state, isA<SuccessState<List<Reading>>>());
    expect(vm.isOffline, isTrue);
    expect(vm.cacheSavedAt, DateTime(2026, 12, 4, 14, 32));
    final error = await vm.add(title: 'Outro', author: 'X');
    expect(error, contains('offline'));
    expect(remote.docs.length, 1);
  });

  test('editar e remover atualizam a lista', () async {
    final vm = await build();
    await vm.add(title: 'Iracema', author: 'José de Alencar');
    final r = (vm.state as SuccessState<List<Reading>>).data.single;

    expect(await vm.edit(r.copyWith(status: ReadingStatus.finished)), isNull);
    expect(
      (vm.state as SuccessState<List<Reading>>).data.single.status,
      ReadingStatus.finished,
    );

    expect(await vm.remove(r.id), isNull);
    expect(vm.state, isA<EmptyState<List<Reading>>>());
  });

  test('leituras de outro usuário não aparecem na lista', () async {
    final vm = await build();
    final other = ReadingsViewModel(
      uid: 'userB',
      repository: await buildRepository(remote),
    );
    await other.add(title: 'Livro do B', author: 'B');
    await vm.load();
    expect(vm.state, isA<EmptyState<List<Reading>>>());
  });

  test('loading permanece enquanto a fonte remota não responde', () async {
    final vm = await build();
    remote.gate = Completer<void>();
    final future = vm.load();
    expect(vm.state, isA<LoadingState<List<Reading>>>());
    remote.gate!.complete();
    await future;
    expect(vm.state, isA<EmptyState<List<Reading>>>());
  });
}
