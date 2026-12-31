import 'package:flutter/foundation.dart';

/// Posição de onde continuar a leitura. Só quem a criou sabe interpretá-la.
abstract interface class AdminPageCursor {}

/// Uma página lida pelo repositório. Sem [cursor], não há próxima.
class AdminListPage<T> {
  const AdminListPage({
    required this.items,
    required this.cursor,
    required this.isFromCache,
  });

  final List<T> items;
  final AdminPageCursor? cursor;
  final bool isFromCache;
}

/// O que uma lista paginada mostra agora.
class AdminPagedState<T> {
  const AdminPagedState({
    this.items = const [],
    this.isLoading = true,
    this.isLoadingMore = false,
    this.isFromCache = false,
    this.cursor,
    this.error,
  });

  final List<T> items;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isFromCache;
  final AdminPageCursor? cursor;
  final Object? error;

  bool get hasMore => cursor != null;

  /// Lista vazia vinda do cache é falta de conexão sem nada salvo, não
  /// ausência de itens.
  bool get isOfflineWithoutCache => isFromCache && items.isEmpty && !isLoading;

  AdminPagedState<T> loadingMore() => AdminPagedState<T>(
    items: items,
    isLoading: false,
    isLoadingMore: true,
    isFromCache: isFromCache,
    cursor: cursor,
  );

  /// Falhou, mas o que já estava na tela continua lá.
  AdminPagedState<T> failed(Object error) => AdminPagedState<T>(
    items: items,
    isLoading: false,
    isFromCache: isFromCache,
    cursor: cursor,
    error: error,
  );

  AdminPagedState<T> withItems(Iterable<T> items) => AdminPagedState<T>(
    items: List<T>.unmodifiable(items),
    isLoading: isLoading,
    isLoadingMore: isLoadingMore,
    isFromCache: isFromCache,
    cursor: cursor,
    error: error,
  );
}

/// Lista lida página a página, uma leitura única por página.
///
/// Reúne o que toda lista do painel precisa: descartar a resposta de um filtro
/// antigo, não repetir item entre páginas, tentar de novo só o que falhou e
/// atualizar sem esvaziar a tela.
/// Quem estende diz como ler uma página e qual é o id de cada item.
abstract class AdminPagedController<T> extends ChangeNotifier {
  AdminPagedState<T> _state = AdminPagedState<T>();
  late Future<void> Function() _lastAttempt = reload;
  int _lastRead = 0;
  bool _disposed = false;

  AdminPagedState<T> get state => _state;

  @protected
  Future<AdminListPage<T>> readPage(AdminPageCursor? after);

  @protected
  String idOf(T item);

  /// Itens que acabaram de entrar na tela, para completar o que vem de outra
  /// fonte.
  @protected
  void onItemsShown(List<T> items) {}

  /// Começa de novo: esvazia a lista e lê a primeira página.
  Future<void> reload() async {
    final page = await _read(
      retry: reload,
      meanwhile: AdminPagedState<T>(),
      read: () => readPage(null),
      whenDone: _firstPage,
    );
    if (page != null) onItemsShown(page.items);
  }

  Future<void> loadNextPage() async {
    final cursor = _state.cursor;
    if (cursor == null || _state.isLoadingMore) return;
    final page = await _read(
      retry: loadNextPage,
      meanwhile: _state.loadingMore(),
      read: () => readPage(cursor),
      whenDone: _nextPage,
    );
    if (page != null) onItemsShown(page.items);
  }

  /// Relê o que já está na tela. A lista antiga fica até a nova chegar.
  Future<void> refresh() async {
    if (_state.isLoading || _state.isLoadingMore) return;
    if (_state.items.isEmpty) return reload();
    final page = await _read(
      retry: refresh,
      meanwhile: _state,
      read: () => _readFirst(_state.items.length),
      whenDone: _firstPage,
    );
    if (page != null) onItemsShown(page.items);
  }

  /// As primeiras páginas, até somar [count] itens ou acabar a lista.
  Future<AdminListPage<T>> _readFirst(int count) async {
    final items = <String, T>{};
    var fromCache = false;
    AdminPageCursor? cursor;
    do {
      final page = await readPage(cursor);
      for (final item in page.items) {
        items[idOf(item)] = item;
      }
      fromCache = fromCache || page.isFromCache;
      cursor = page.cursor;
    } while (cursor != null && items.length < count);
    return AdminListPage<T>(
      items: items.values.toList(),
      cursor: cursor,
      isFromCache: fromCache,
    );
  }

  /// Repete a última leitura: a lista inteira ou só a página que faltou.
  Future<void> retry() => _lastAttempt();

  /// Esvazia a lista e faz uma consulta que não vem em páginas. Devolve `null`
  /// se ela falhar ou se outra leitura tomar o seu lugar.
  @protected
  Future<R?> lookUp<R>(
    Future<R> Function() read, {
    required void Function(R result) onResult,
  }) => _read(
    retry: () => lookUp<R>(read, onResult: onResult),
    meanwhile: AdminPagedState<T>(),
    read: read,
    whenDone: (result) {
      onResult(result);
      return AdminPagedState<T>(isLoading: false);
    },
  );

  /// Troca itens que já estão na tela, sem nova leitura.
  @protected
  void updateItems(T Function(T item) update) =>
      _show(_state.withItems(_state.items.map(update)));

  /// Só a leitura mais nova vale; a resposta de uma anterior é descartada.
  Future<R?> _read<R>({
    required Future<void> Function() retry,
    required AdminPagedState<T> meanwhile,
    required Future<R> Function() read,
    required AdminPagedState<T> Function(R result) whenDone,
  }) async {
    final id = ++_lastRead;
    _lastAttempt = retry;
    _show(meanwhile);
    try {
      final result = await read();
      if (id != _lastRead || _disposed) return null;
      _show(whenDone(result));
      return result;
    } on Object catch (error) {
      if (id == _lastRead) _show(_state.failed(error));
      return null;
    }
  }

  AdminPagedState<T> _firstPage(AdminListPage<T> page) => AdminPagedState<T>(
    items: List<T>.unmodifiable(page.items),
    isLoading: false,
    isFromCache: page.isFromCache,
    cursor: page.cursor,
  );

  AdminPagedState<T> _nextPage(AdminListPage<T> page) => AdminPagedState<T>(
    // O item que mudou de posição entre as leituras fica uma vez só.
    items: List<T>.unmodifiable(
      <String, T>{
        for (final item in _state.items) idOf(item): item,
        for (final item in page.items) idOf(item): item,
      }.values,
    ),
    isLoading: false,
    isFromCache: _state.isFromCache || page.isFromCache,
    cursor: page.cursor,
  );

  void _show(AdminPagedState<T> state) {
    // Resposta que chega depois de a página fechar não tem a quem avisar.
    if (_disposed) return;
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
