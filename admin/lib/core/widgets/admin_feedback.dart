import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/admin_colors.dart';

/// Mensagem de estado vazio ou de falha, com a ação que resolve.
class AdminMessageCard extends StatelessWidget {
  const AdminMessageCard({
    required this.icon,
    required this.message,
    this.action,
    super.key,
  });

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Column(
          children: <Widget>[
            Icon(icon, size: 36, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (action != null) ...<Widget>[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// A leitura falhou e não há nada para mostrar no lugar.
class AdminLoadError extends StatelessWidget {
  const AdminLoadError({
    required this.message,
    required this.onRetry,
    super.key,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => AdminMessageCard(
    icon: Icons.cloud_off_outlined,
    message: message,
    action: OutlinedButton.icon(
      onPressed: onRetry,
      icon: const Icon(Icons.refresh),
      label: const Text('Tentar novamente'),
    ),
  );
}

/// A leitura falhou, mas o que já estava na tela continua valendo.
class AdminInlineError extends StatelessWidget {
  const AdminInlineError({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      onPressed: onRetry,
      icon: const Icon(Icons.refresh),
      label: const Text('Erro ao atualizar. Tentar novamente'),
    ),
  );
}

/// Fim da página de um registro que não existe mais, excluído aqui ou antes.
class AdminGoneCard extends StatelessWidget {
  const AdminGoneCard({
    required this.icon,
    required this.message,
    required this.backLabel,
    required this.backRoute,
    super.key,
  });

  final IconData icon;
  final String message;
  final String backLabel;
  final String backRoute;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: AdminMessageCard(
      icon: icon,
      message: message,
      action: OutlinedButton.icon(
        onPressed: () => context.go(backRoute),
        icon: const Icon(Icons.arrow_back),
        label: Text(backLabel),
      ),
    ),
  );
}

/// Aviso em faixa colorida, acima do conteúdo a que se refere.
class AdminNotice extends StatelessWidget {
  const AdminNotice({
    required this.color,
    required this.foreground,
    required this.icon,
    required this.child,
    this.trailing,
    super.key,
  });

  final Color color;
  final Color foreground;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: const BorderRadius.all(Radius.circular(10)),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: foreground),
          const SizedBox(width: 12),
          Expanded(
            child: DefaultTextStyle.merge(
              style: TextStyle(color: foreground),
              child: child,
            ),
          ),
          ?trailing,
        ],
      ),
    ),
  );
}

/// Os dados vieram do que estava salvo, não do servidor.
class AdminOfflineBanner extends StatelessWidget {
  const AdminOfflineBanner({
    this.message = 'Exibindo dados em cache; conecte-se para ver atualizações.',
    super.key,
  });

  final String message;

  @override
  Widget build(BuildContext context) => AdminNotice(
    color: AdminColors.warningContainer,
    foreground: AdminColors.onWarningContainer,
    icon: Icons.cloud_off_outlined,
    child: Text(message),
  );
}

/// Esqueleto de uma lista. [leading] é o que cada linha tem à esquerda.
class AdminListSkeleton extends StatelessWidget {
  const AdminListSkeleton({required this.label, this.leading, super.key});

  final String label;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    liveRegion: true,
    child: Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          const LinearProgressIndicator(),
          for (var row = 0; row < 3; row++)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: <Widget>[
                  if (leading != null) ...<Widget>[
                    leading!,
                    const SizedBox(width: 16),
                  ],
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      AdminSkeletonBar(220, 14),
                      SizedBox(height: 10),
                      AdminSkeletonBar(140, 12),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class AdminSkeletonBar extends StatelessWidget {
  const AdminSkeletonBar(this.width, this.height, {super.key});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(4),
    ),
  );
}
