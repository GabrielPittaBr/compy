import 'dart:async';
import 'dart:math';

import '../../../core/lists/admin_paged_list.dart';
import '../data/admin_users_repository.dart';

/// Pesquisa de Usuários. Por nome ou handle, uma lista paginada de perfis; por
/// UID ou e-mail, uma consulta exata que acha no máximo um.
class AdminUsersController extends AdminPagedController<AdminUserListItem> {
  AdminUsersController(this._repository);

  final AdminUsersRepository _repository;
  AdminUserSearchType _type = AdminUserSearchType.name;
  String _query = '';
  bool _exactNotFound = false;

  bool get exactNotFound => _exactNotFound;

  /// A última pesquisa foi por UID ou e-mail?
  bool get isExact =>
      _type == AdminUserSearchType.uid || _type == AdminUserSearchType.email;

  /// Devolve o usuário da consulta exata, se ela achou um.
  Future<AdminUserDetailsResult?> search(
    AdminUserSearchType type,
    String query,
  ) async {
    _type = type;
    _query = query;
    _exactNotFound = false;
    if (!isExact) {
      await reload();
      return null;
    }
    return lookUp<AdminUserDetailsResult?>(
      () async => query.trim().isEmpty
          ? null
          : await _repository.findExact(type, query),
      onResult: (found) => _exactNotFound = found == null,
    );
  }

  @override
  Future<AdminListPage<AdminUserListItem>> readPage(AdminPageCursor? after) =>
      _repository.searchProfiles(_type, _query, after: after);

  @override
  String idOf(AdminUserListItem item) => item.profile.uid;

  /// O estado da conta vem depois dos perfis, em lotes do tamanho que a
  /// Callable aceita.
  @override
  void onItemsShown(List<AdminUserListItem> items) {
    final waiting = <AdminUserListItem>[
      for (final item in items)
        if (item.authState == AdminUserAuthState.loading) item,
    ];
    const size = AdminUsersQueryPlan.pageSize;
    for (var start = 0; start < waiting.length; start += size) {
      final end = min(start + size, waiting.length);
      unawaited(_completeAuthStates(waiting.sublist(start, end)));
    }
  }

  Future<void> _completeAuthStates(List<AdminUserListItem> waiting) async {
    final states = await _repository.loadAuthStates(<String>[
      for (final item in waiting) item.profile.uid,
    ]);
    // Compara os próprios itens, não o uid: a resposta de uma busca antiga não
    // mexe no que a nova pôs na tela.
    final pending = Set<AdminUserListItem>.identity()..addAll(waiting);
    updateItems(
      (item) => pending.contains(item)
          ? AdminUserListItem(
              profile: item.profile,
              authState: states[item.profile.uid] ?? item.authState,
            )
          : item,
    );
  }
}
