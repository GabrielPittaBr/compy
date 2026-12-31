import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';

/// Recado no lugar do conteúdo: lista vazia, busca sem resultado, falha de
/// carga. Com [onRetry], ganha o "Tentar novamente".
///
/// Quando o vazio merece ícone, título e um próximo passo, use `EmptyState`.
class CenteredMessage extends StatelessWidget {
  const CenteredMessage(
    this.text, {
    this.onRetry,
    this.padding = const EdgeInsets.all(24),
    super.key,
  });

  final String text;
  final VoidCallback? onRetry;

  /// Troque só quando a tela em volta já tem margem própria.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.onSurfaceMuted),
            ),
            if (onRetry != null)
              TextButton(
                onPressed: onRetry,
                child: const Text(AppStrings.commonRetry),
              ),
          ],
        ),
      ),
    );
  }
}
