import 'package:cloud_firestore/cloud_firestore.dart';

import 'admin_paged_list.dart';

extension AdminQueryPaging on Query<Map<String, dynamic>> {
  /// Só o que começa com [prefix] no campo da ordenação atual.
  Query<Map<String, dynamic>> startingWith(String prefix) =>
      startAt(<Object?>[prefix]).endAt(<Object?>['$prefix\uf8ff']);

  /// Continua de onde a página que devolveu [cursor] parou.
  Query<Map<String, dynamic>> continuingFrom(AdminPageCursor? cursor) =>
      switch (cursor) {
        null => this,
        _FirestoreCursor(:final document) => startAfterDocument(document),
        _ => throw ArgumentError.value(
          cursor,
          'cursor',
          'Cursor de outra implementação.',
        ),
      };
}

extension AdminSnapshotPaging on QuerySnapshot<Map<String, dynamic>> {
  /// Os documentos lidos como página; menos que [pageSize] é a última.
  AdminListPage<T> toPage<T>(
    int pageSize,
    T Function(String id, Map<String, dynamic> data) fromDocument,
  ) => AdminListPage<T>(
    items: <T>[for (final doc in docs) fromDocument(doc.id, doc.data())],
    cursor: docs.length == pageSize ? _FirestoreCursor(docs.last) : null,
    isFromCache: metadata.isFromCache,
  );
}

class _FirestoreCursor implements AdminPageCursor {
  const _FirestoreCursor(this.document);

  final DocumentSnapshot<Map<String, dynamic>> document;
}
