import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';

import 'admin_operations.dart';

/// Operação que exige um motivo: excluir, suspender ou reativar.
///
/// Guarda o motivo digitado e o desfecho do último envio. Quando não dá para
/// saber se o servidor recebeu o pedido, repetir a mesma operação com o mesmo
/// motivo reaproveita o id, e o servidor não a executa duas vezes.
class AdminReasonedOperation extends ChangeNotifier {
  final TextEditingController reasonController = TextEditingController();

  String? _running;
  bool _blocked = false;
  bool _reasonAsked = false;
  bool _disposed = false;
  String? _error;
  ({String signature, String id})? _pending;

  bool get isRunning => _running != null;

  /// A operação em andamento é a de nome [name]?
  bool runs(String name) => _running == name;

  bool get isBlocked => _blocked;
  bool get canStart => !isRunning && !_blocked;

  /// Com um envio sem desfecho, mudar o motivo criaria outra operação.
  bool get canEditReason => canStart && _pending == null;

  String? get error => _error;

  String? get reasonError =>
      _reasonAsked &&
          !isValidAdminReason(normalizeAdminReason(reasonController.text))
      ? 'Informe um motivo com 10 a 500 caracteres após normalização.'
      : null;

  /// O motivo pronto para enviar, ou `null` depois de apontar o que falta.
  String? takeReason() {
    if (!canStart) return null;
    final reason = normalizeAdminReason(reasonController.text);
    final valid = isValidAdminReason(reason);
    _reasonAsked = !valid;
    _error = null;
    notifyListeners();
    return valid ? reason : null;
  }

  /// O motivo mudou: a falha anterior deixa de valer.
  void reasonEdited() {
    if (_error == null && !_reasonAsked) return;
    _error = null;
    notifyListeners();
  }

  /// Envia a operação [name] sobre [target]. Devolve `null` se falhar, com a
  /// mensagem em [error]. [onFailure] recebe o código do servidor e termina
  /// antes de os botões serem liberados.
  Future<R?> run<R>(
    String name, {
    required String target,
    required String reason,
    required Future<R> Function(String operationId) send,
    required String Function(Object error) describe,
    Future<void> Function(String? code)? onFailure,
    Set<String> blockedBy = const <String>{'permission-denied'},
  }) async {
    final signature = '$target\u0000$name\u0000$reason';
    final pending = _pending;
    final operationId = pending != null && pending.signature == signature
        ? pending.id
        : newAdminOperationId();
    _pending = (signature: signature, id: operationId);
    _running = name;
    _error = null;
    notifyListeners();
    try {
      final result = await send(operationId);
      _pending = null;
      return result;
    } on Object catch (error) {
      _error = describe(error);
      if (isTerminalAdminOperationFailure(error)) _pending = null;
      final code = error is FirebaseFunctionsException ? error.code : null;
      if (blockedBy.contains(code)) _blocked = true;
      _notify();
      await onFailure?.call(code);
      return null;
    } finally {
      _running = null;
      _notify();
    }
  }

  /// Nenhuma ação serve mais para este alvo até a página ser recarregada.
  void block() {
    _blocked = true;
    _notify();
  }

  /// A resposta pode chegar depois de a página fechar.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    reasonController.dispose();
    super.dispose();
  }
}

/// Campo do motivo e, embaixo dele, o que houve com o último envio.
class AdminReasonField extends StatelessWidget {
  const AdminReasonField({
    required this.operation,
    required this.hint,
    required this.blockedMessage,
    super.key,
  });

  final AdminReasonedOperation operation;
  final String hint;
  final String blockedMessage;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Semantics(
        label: 'Motivo obrigatório',
        textField: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: TextField(
            controller: operation.reasonController,
            enabled: operation.canEditReason,
            minLines: 2,
            maxLines: 4,
            maxLength: 500,
            textInputAction: TextInputAction.newline,
            decoration: InputDecoration(
              labelText: 'Motivo obrigatório',
              hintText: hint,
              errorText: operation.reasonError,
            ),
            onChanged: (_) => operation.reasonEdited(),
          ),
        ),
      ),
      if (operation.error != null) ...<Widget>[
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            operation.error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ],
      if (operation.isBlocked) ...<Widget>[
        const SizedBox(height: 8),
        Text(blockedMessage),
      ],
      if (operation.isRunning) ...<Widget>[
        const SizedBox(height: 8),
        Semantics(
          label: 'Operação em andamento',
          liveRegion: true,
          child: const Text('Aguardando confirmação do servidor…'),
        ),
      ],
    ],
  );
}

/// Ícone do botão que envia: vira um indicador enquanto espera o servidor.
class AdminBusyIcon extends StatelessWidget {
  const AdminBusyIcon(this.icon, {required this.busy, super.key});

  final IconData icon;
  final bool busy;

  @override
  Widget build(BuildContext context) => busy
      ? const SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : Icon(icon);
}
