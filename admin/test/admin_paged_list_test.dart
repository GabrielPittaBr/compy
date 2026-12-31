import 'dart:async';

import 'package:compy_admin/core/lists/admin_paged_list.dart';
import 'package:flutter_test/flutter_test.dart';

class _Cursor implements AdminPageCursor {}

/// Cada leitura fica pendente até o teste responder.
class _List extends AdminPagedController<String> {
  final List<(AdminPageCursor?, Completer<AdminListPage<String>>)> reads =
      <(AdminPageCursor?, Completer<AdminListPage<String>>)>[];
  final List<List<String>> shown = <List<String>>[];

  @override
  Future<AdminListPage<String>> readPage(AdminPageCursor? after) {
    final answer = Completer<AdminListPage<String>>();
    reads.add((after, answer));
    return answer.future;
  }

  @override
  String idOf(String item) => item.split(':').first;

  @override
  void onItemsShown(List<String> items) => shown.add(items);

  Future<void> answer(int read, List<String> items, {_Cursor? cursor}) async {
    reads[read].$2.complete(
      AdminListPage<String>(items: items, cursor: cursor, isFromCache: false),
    );
    await pumpEventQueue();
  }

  Future<void> fail(int read) async {
    reads[read].$2.completeError(StateError('sem rede'));
    await pumpEventQueue();
  }
}

void main() {
  test('a resposta de uma leitura antiga não substitui a nova', () async {
    final list = _List();
    unawaited(list.reload());
    unawaited(list.reload());
    await list.answer(1, <String>['novo']);
    await list.answer(0, <String>['velho']);

    expect(list.state.items, <String>['novo']);
    expect(list.shown, <List<String>>[
      <String>['novo'],
    ]);
  });

  test('o item que mudou de página aparece uma vez, na versão nova', () async {
    final list = _List();
    unawaited(list.reload());
    await list.answer(0, <String>['a:1', 'b:1'], cursor: _Cursor());
    unawaited(list.loadNextPage());
    await list.answer(1, <String>['b:2', 'c:1']);

    expect(list.state.items, <String>['a:1', 'b:2', 'c:1']);
    expect(list.state.hasMore, isFalse);
  });

  test('tentar de novo repete só a página que faltou', () async {
    final list = _List();
    final cursor = _Cursor();
    unawaited(list.reload());
    await list.answer(0, <String>['a'], cursor: cursor);
    unawaited(list.loadNextPage());
    await list.fail(1);
    expect(list.state.items, <String>['a']);
    expect(list.state.error, isNotNull);

    unawaited(list.retry());
    expect(list.reads.last.$1, same(cursor));
    expect(list.state.error, isNull);
    await list.answer(2, <String>['b']);
    expect(list.state.items, <String>['a', 'b']);
  });

  test('a resposta que chega depois de a página fechar é ignorada', () async {
    final list = _List();
    unawaited(list.reload());
    list.dispose();
    await list.answer(0, <String>['a']);
    expect(list.state.items, isEmpty);
  });
}
