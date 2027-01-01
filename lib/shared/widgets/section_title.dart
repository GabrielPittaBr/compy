import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Título de uma seção da tela, como "Eventos próximos" e "Participantes".
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key}) : style = textStyle;

  /// Rótulo de um grupo dentro de um formulário ou de uma folha.
  const SectionTitle.small(this.text, {super.key}) : style = smallTextStyle;

  static const TextStyle textStyle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: AppColors.onSurface,
  );
  static const TextStyle smallTextStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.onSurface,
  );

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Text(text, style: style);
}
