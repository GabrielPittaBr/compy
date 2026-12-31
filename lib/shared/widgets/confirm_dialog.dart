import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';

/// Peso do botão que confirma.
enum ConfirmTone {
  /// Texto vermelho: apaga, encerra ou desfaz algo.
  destructive,

  /// Texto comum.
  neutral,

  /// Botão cheio: o caminho que o app recomenda.
  primary,
}

/// Pergunta antes de agir. Devolve `true` só quando a pessoa confirma: tocar
/// fora do diálogo ou voltar conta como "não".
///
/// Diálogo com campo, senha ou espera (excluir evento, excluir conta) não cabe
/// aqui e continua com o próprio widget.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
  String cancel = AppStrings.commonCancel,
  ConfirmTone tone = ConfirmTone.destructive,
  Widget? icon,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      void accept() => Navigator.of(dialogContext).pop(true);
      return AlertDialog(
        icon: icon,
        title: Text(title),
        content: Text(body),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(cancel),
          ),
          if (tone == ConfirmTone.primary)
            FilledButton(onPressed: accept, child: Text(confirm))
          else
            TextButton(
              onPressed: accept,
              style: tone == ConfirmTone.destructive
                  ? TextButton.styleFrom(foregroundColor: AppColors.error)
                  : null,
              child: Text(confirm),
            ),
        ],
      );
    },
  );
  return confirmed ?? false;
}
