import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:compy_admin/features/places/data/admin_places_repository.dart';
import 'package:flutter_test/flutter_test.dart';

final Timestamp _read = Timestamp.fromMillisecondsSinceEpoch(1000);

// ignore: subtype_of_sealed_class, must_be_immutable
class _Document extends Fake
    implements DocumentReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class, must_be_immutable
class _Places extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) => _Document();
}

// ignore: subtype_of_sealed_class, must_be_immutable
class _Snapshot extends Fake implements DocumentSnapshot<Map<String, dynamic>> {
  _Snapshot(this._data);

  final Map<String, dynamic>? _data;

  @override
  bool get exists => _data != null;

  @override
  Map<String, dynamic>? data() => _data;
}

/// Uma transação sobre um único local; guarda o que seria gravado.
class _Transaction extends Fake implements Transaction {
  _Transaction(this.place);

  final Map<String, dynamic>? place;
  Map<String, dynamic>? written;

  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
    DocumentReference<T> documentReference,
  ) async => _Snapshot(place) as DocumentSnapshot<T>;

  @override
  Transaction update(
    DocumentReference<Object?> documentReference,
    Map<String, dynamic> data,
  ) {
    written = data;
    return this;
  }
}

class _Firestore extends Fake implements FirebaseFirestore {
  _Firestore(this.transaction);

  final _Transaction transaction;

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      _Places();

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> handler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) => handler(transaction);
}

void main() {
  Future<Map<String, dynamic>?> deactivate(Map<String, dynamic>? place) async {
    final transaction = _Transaction(place);
    await FirebaseAdminPlacesRepository(
      _Firestore(transaction),
    ).setPlaceStatus('p1', 'inactive', expectedUpdatedAt: _read);
    return transaction.written;
  }

  Matcher failsWith(AdminPlaceOperationErrorCode code) => throwsA(
    isA<AdminPlaceOperationError>().having((error) => error.code, 'code', code),
  );

  test('troca só o estado e a data da alteração', () async {
    final written = await deactivate(<String, dynamic>{
      'status': 'active',
      'updatedAt': _read,
    });
    expect(written!.keys, <String>['status', 'updatedAt']);
    expect(written['status'], 'inactive');
    expect(written['updatedAt'], isA<FieldValue>());
  });

  test('não grava por cima de quem mudou o local antes', () {
    expect(
      deactivate(<String, dynamic>{
        'status': 'active',
        'updatedAt': Timestamp.fromMillisecondsSinceEpoch(2000),
      }),
      failsWith(AdminPlaceOperationErrorCode.conflict),
    );
  });

  test('recusa local inexistente, malformado ou já nesse estado', () {
    expect(deactivate(null), failsWith(AdminPlaceOperationErrorCode.notFound));
    expect(
      deactivate(<String, dynamic>{'status': 'active'}),
      failsWith(AdminPlaceOperationErrorCode.malformedDocument),
    );
    expect(
      deactivate(<String, dynamic>{'status': 'x', 'updatedAt': _read}),
      failsWith(AdminPlaceOperationErrorCode.malformedDocument),
    );
    expect(
      deactivate(<String, dynamic>{'status': 'inactive', 'updatedAt': _read}),
      failsWith(AdminPlaceOperationErrorCode.alreadyInState),
    );
  });
}
