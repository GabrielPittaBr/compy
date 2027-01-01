// ignore_for_file: subtype_of_sealed_class, must_be_immutable
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mvp_compy/core/utils/firestore_queries.dart';

/// Anota os recortes pedidos, na ordem.
class _Consulta extends Fake implements Query<Map<String, dynamic>> {
  final List<String> recortes = <String>[];

  @override
  Query<Map<String, dynamic>> orderBy(Object field, {bool descending = false}) {
    recortes.add('orderBy $field');
    return this;
  }

  @override
  Query<Map<String, dynamic>> startAt(Iterable<Object?> values) {
    recortes.add('startAt ${values.single}');
    return this;
  }

  @override
  Query<Map<String, dynamic>> endAt(Iterable<Object?> values) {
    recortes.add('endAt ${values.single}');
    return this;
  }

  @override
  Query<Map<String, dynamic>> where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) {
    final desde = isGreaterThanOrEqualTo as Timestamp?;
    recortes.add('$field >= ${desde?.toDate().toUtc()}');
    return this;
  }
}

void main() {
  test('startingWith fecha a faixa no prefixo, sem perder o fim', () {
    final consulta = _Consulta()..startingWith('handle', '@an');

    // O último caractere não aparece no editor: sem ele, a busca por "an" só
    // acharia quem se chama exatamente "an".
    expect(consulta.recortes, <String>[
      'orderBy handle',
      'startAt @an',
      'endAt @an${String.fromCharCode(0xF8FF)}',
    ]);
  });

  test('since só recorta quando há data', () {
    final consulta = _Consulta()..since('dateTime', null);
    expect(consulta.recortes, isEmpty);

    consulta.since('dateTime', DateTime.utc(2026, 5));
    expect(consulta.recortes, <String>['dateTime >= 2026-05-01 00:00:00.000Z']);
  });
}
