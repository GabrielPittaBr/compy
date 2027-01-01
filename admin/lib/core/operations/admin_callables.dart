import 'package:cloud_functions/cloud_functions.dart';

typedef AdminCallableInvoker = Future<Object?> Function(
  String functionName,
  Map<String, Object?> payload,
);

/// Chama as Functions do painel. Nos testes, [invoker] recebe o nome e o
/// payload exatos.
class AdminCallables {
  const AdminCallables({this.functions, this.invoker});

  final FirebaseFunctions? functions;
  final AdminCallableInvoker? invoker;

  Future<Object?> call(String name, Map<String, Object?> payload) async {
    final invoker = this.invoker;
    if (invoker != null) return invoker(name, payload);
    // Resolvido só no uso: os testes de tela não inicializam o Firebase.
    final functions =
        this.functions ??
        FirebaseFunctions.instanceFor(region: 'southamerica-east1');
    return (await functions.httpsCallable(name).call<Object?>(payload)).data;
  }
}

/// Confirmação do servidor de que algo foi excluído de vez.
class AdminDeletionResult {
  const AdminDeletionResult({required this.id, required this.completedAt});

  final String id;
  final DateTime completedAt;

  /// [idField] é o nome do id na resposta: `uid` ou `eventId`.
  factory AdminDeletionResult.fromCallable(
    Object? value, {
    required String idField,
  }) {
    if (value case {'completedAt': final String rawDate}) {
      final id = (value as Map)[idField];
      final completedAt = DateTime.tryParse(rawDate);
      if (id is String && id.isNotEmpty && completedAt != null) {
        return AdminDeletionResult(id: id, completedAt: completedAt.toUtc());
      }
    }
    throw const FormatException('Retorno da exclusão inválido.');
  }
}
