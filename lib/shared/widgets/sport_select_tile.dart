import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../models/sport.dart';

/// Grade com todas as modalidades, para escolher uma ou várias.
///
/// Não rola sozinha: quem rola é a tela ou a folha em volta.
class SportGrid extends StatelessWidget {
  const SportGrid({
    required this.isSelected,
    required this.onTap,
    this.rowSpacing = 12,
    super.key,
  });

  final bool Function(Sport sport) isSelected;

  /// `null` desabilita a grade inteira.
  final ValueChanged<Sport>? onTap;
  final double rowSpacing;

  @override
  Widget build(BuildContext context) {
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      // Altura fixa, não proporção: por proporção a altura da célula segue a
      // largura da tela, e em tela estreita "Tênis de mesa" e "Futebol de
      // areia" perdiam a segunda linha. 52 do círculo + 6 + duas linhas de
      // 11pt, com folga para fonte maior.
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: rowSpacing,
        crossAxisSpacing: 12,
        mainAxisExtent: 104,
      ),
      children: <Widget>[
        for (final sport in Sport.values)
          SportSelectTile(
            sport: sport,
            isSelected: isSelected(sport),
            onTap: onTap == null ? null : () => onTap!(sport),
          ),
      ],
    );
  }
}

/// Ladrilho de modalidade em grade, com estado de seleção.
///
/// Compartilhado entre o filtro de eventos (seleção única) e a escolha de
/// esportes favoritos (múltipla): quem decide o que "selecionado" significa é
/// quem monta a grade — aqui só muda a aparência.
class SportSelectTile extends StatelessWidget {
  const SportSelectTile({
    required this.sport,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final Sport sport;
  final bool isSelected;

  /// `null` desabilita o ladrilho — sem toque e sem ripple.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected
                  ? sport.color.withValues(alpha: 0.18)
                  : AppColors.surfaceMuted,
              border: Border.all(
                color: isSelected ? sport.color : AppColors.outline,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Icon(
              sport.icon,
              color: isSelected ? sport.color : AppColors.onSurfaceMuted,
            ),
          ),
          const SizedBox(height: 6),
          // Flexible: "Tênis de mesa" ocupa duas linhas, e com fonte
          // ampliada pelo sistema ocuparia mais altura do que a célula tem.
          // Sem isto o rótulo estoura a grade em vez de encolher.
          Flexible(
            child: Text(
              sport.label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                color:
                    isSelected ? AppColors.onSurface : AppColors.onSurfaceMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
