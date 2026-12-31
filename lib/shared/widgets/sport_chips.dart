import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../models/sport.dart';

/// Modalidades em etiquetas com ícone, só para leitura: as favoritas do perfil
/// e, em [compact], as que um local oferece.
class SportChips extends StatelessWidget {
  const SportChips(this.sports, {this.compact = false, super.key});

  final Iterable<Sport> sports;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final sport in sports)
          Container(
            padding: compact
                ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
                : const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(compact ? 16 : 20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(sport.icon, size: compact ? 14 : 16, color: sport.color),
                const SizedBox(width: 6),
                Text(
                  sport.label,
                  style: compact
                      ? const TextStyle(fontSize: 12)
                      : const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
