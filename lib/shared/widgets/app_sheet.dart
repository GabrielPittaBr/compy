import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Folha que sobe de baixo, com alça e a altura do próprio conteúdo.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: builder,
    );

/// Uma linha da folha de [pickFromSheet] e o valor que ela devolve.
class SheetOption<T> {
  const SheetOption(
    this.value,
    this.label, {
    this.detail,
    this.icon,
    this.iconColor,
    this.selected = false,
  });

  final T value;
  final String label;
  final String? detail;
  final IconData? icon;
  final Color? iconColor;

  /// Marca a escolha atual com um "check" à direita.
  final bool selected;
}

/// Pergunta "qual destes?" numa folha rolável e devolve o valor escolhido, ou
/// `null` quando a pessoa fecha sem escolher. [empty] aparece quando não há
/// opção nenhuma.
Future<T?> pickFromSheet<T>(
  BuildContext context,
  List<SheetOption<T>> options, {
  String? empty,
}) =>
    showModalBottomSheet<T>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: <Widget>[
            if (options.isEmpty && empty != null)
              Padding(padding: const EdgeInsets.all(24), child: Text(empty)),
            for (final option in options)
              ListTile(
                leading: option.icon == null
                    ? null
                    : Icon(option.icon, color: option.iconColor),
                title: Text(option.label),
                subtitle: option.detail == null ? null : Text(option.detail!),
                trailing: option.selected
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(option.value),
              ),
          ],
        ),
      ),
    );
