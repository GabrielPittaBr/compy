import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../models/user_summary.dart';
import 'app_network_image.dart';

/// Avatar de um Usuário, tolerante a usuário ausente, sem foto ou com foto
/// que não carrega.
///
/// O chat pode estar carregando a conversa, ou a conversa pode ter chegado
/// sem `memberSummaries`; um participante de evento pode não ter foto. Em
/// todos esses casos há um avatar para desenhar e nenhuma URL válida, então
/// o ícone genérico aparece no lugar da imagem de rede. Ele também cobre a
/// espera e a falha do download.
class UserAvatar extends StatelessWidget {
  const UserAvatar({required this.user, this.radius = 16, super.key});

  final UserSummary? user;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = user?.avatarUrl ?? '';
    final uri = Uri.tryParse(url);
    final valid = !AppAssets.isPlaceholderAvatar(url) &&
        uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
    final icon =
        Icon(Icons.person, size: radius, color: AppColors.onSurfaceMuted);
    return ClipOval(
      child: valid
          ? AppNetworkImage(
              url: url,
              width: radius * 2,
              height: radius * 2,
              fallback: icon,
              fallbackWhileLoading: true,
            )
          : Container(
              width: radius * 2,
              height: radius * 2,
              color: AppColors.surfaceMuted,
              alignment: Alignment.center,
              child: icon,
            ),
    );
  }
}
