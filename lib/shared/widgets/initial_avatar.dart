import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Círculo com a foto da pessoa ou, sem foto, a inicial do nome dela.
///
/// Diferente do `UserAvatar`, que mostra um ícone genérico: este é o avatar de
/// quem está usando o app. Sem nome ainda, mostra [emptyIcon]. A inicial é só
/// desenho e fica fora da leitura de tela: quem usa põe o rótulo.
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({
    required this.name,
    required this.radius,
    this.image,
    this.emptyIcon = Icons.person,
    super.key,
  });

  final String name;
  final double radius;
  final ImageProvider? image;
  final IconData emptyIcon;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.surfaceMuted,
      backgroundImage: image,
      child: image != null
          ? null
          : trimmed.isEmpty
              ? Icon(
                  emptyIcon,
                  size: radius * 0.65,
                  color: AppColors.onSurfaceMuted,
                )
              : ExcludeSemantics(
                  child: Text(
                    trimmed.characters.first.toUpperCase(),
                    style: TextStyle(
                      fontSize: radius * 0.72,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
    );
  }
}
