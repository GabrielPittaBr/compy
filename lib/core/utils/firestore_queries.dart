import 'package:cloud_firestore/cloud_firestore.dart';

/// Recortes que se repetem nas consultas ao Firestore.
extension FirestoreQueries on Query<Map<String, dynamic>> {
  /// Documentos cujo [field] começa por [prefix], em ordem.
  ///
  /// `\uf8ff` é o último caractere útil da tabela: ele fecha a faixa em "tudo
  /// o que começa com o prefixo". O Firestore compara letra por letra, então
  /// [prefix] tem de chegar na mesma forma em que [field] foi gravado
  /// (minúsculas, sem acento).
  ///
  /// Um campo só, ordenado: o Firestore cria o índice sozinho, sem entrada em
  /// `firestore.indexes.json`.
  Query<Map<String, dynamic>> startingWith(String field, String prefix) =>
      orderBy(field)
          .startAt(<Object>[prefix])
          .endAt(<Object>['$prefix\uf8ff']);

  /// Só os documentos com [field] a partir de [moment]; `null` não filtra.
  Query<Map<String, dynamic>> since(String field, DateTime? moment) =>
      moment == null
          ? this
          : where(field, isGreaterThanOrEqualTo: Timestamp.fromDate(moment));
}
