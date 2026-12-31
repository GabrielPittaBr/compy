import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/app_messages.dart';
import 'providers/auth_providers.dart';

/// Mostra como aviso a falha do [authControllerProvider]: login, cadastro,
/// aceite, sair e excluir conta. Chame no `build` da tela que dispara a ação.
///
/// [handled] recebe o erro antes e devolve `true` quando a tela já o mostrou
/// do próprio jeito.
void showAuthErrors(
  BuildContext context,
  WidgetRef ref, {
  bool Function(Object error)? handled,
}) {
  ref.listen(authControllerProvider, (_, next) {
    next.whenOrNull(
      error: (error, _) {
        if (handled?.call(error) ?? false) return;
        ScaffoldMessenger.of(context)
            .showError(firebaseAuthErrorMessage(error));
      },
    );
  });
}
