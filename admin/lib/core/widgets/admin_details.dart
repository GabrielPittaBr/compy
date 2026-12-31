import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/admin_theme.dart';

/// Título de uma página de detalhes, com o caminho de volta para a lista.
class AdminDetailsHeader extends StatelessWidget {
  const AdminDetailsHeader({
    required this.title,
    required this.backLabel,
    required this.backRoute,
    super.key,
  });

  final String title;
  final String backLabel;
  final String backRoute;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      IconButton(
        tooltip: backLabel,
        onPressed: () => context.go(backRoute),
        icon: const Icon(Icons.arrow_back),
      ),
      const SizedBox(width: 4),
      Expanded(
        child: Text(title, style: Theme.of(context).textTheme.headlineMedium),
      ),
    ],
  );
}

/// "Rótulo: valor" num só texto selecionável, com o rótulo esmaecido.
class AdminDetailLine extends StatelessWidget {
  const AdminDetailLine({
    required this.label,
    required this.value,
    this.valueColor,
    super.key,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: SelectableText.rich(
        TextSpan(
          children: <TextSpan>[
            TextSpan(
              text: '$label: ',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            TextSpan(
              text: value,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: valueColor ?? colors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Etiqueta curta, como a modalidade de um local.
class AdminTag extends StatelessWidget {
  const AdminTag(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Text(
        label,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
      ),
    ),
  );
}

/// Foto da pessoa ou, sem foto válida, as iniciais do nome.
class AdminAvatar extends StatelessWidget {
  const AdminAvatar({
    required this.name,
    required this.url,
    this.radius = 20,
    super.key,
  });

  final String name;
  final String url;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url);
    if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty) {
      return CircleAvatar(radius: radius, backgroundImage: NetworkImage(url));
    }
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .map((word) => word.characters.first.toUpperCase())
        .take(2)
        .join();
    return CircleAvatar(
      radius: radius,
      child: initials.isEmpty
          ? const Icon(Icons.person_outline)
          : ExcludeSemantics(
              child: Text(
                initials,
                style: TextStyle(
                  fontFamily: AdminTheme.displayFamily,
                  fontWeight: FontWeight.w600,
                  fontSize: radius * 0.8,
                ),
              ),
            ),
    );
  }
}

/// Linha de uma lista que abre os detalhes. Em telas estreitas a pílula desce
/// para não espremer o texto.
class AdminListTile extends StatelessWidget {
  const AdminListTile({
    required this.onTap,
    required this.children,
    this.leading,
    this.pill,
    super.key,
  });

  final VoidCallback onTap;
  final List<Widget> children;
  final Widget? leading;
  final Widget? pill;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 600;

  @override
  Widget build(BuildContext context) {
    final compact = isCompact(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
        child: Row(
          children: <Widget>[
            if (leading != null) ...<Widget>[
              leading!,
              const SizedBox(width: 16),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ...children,
                  if (compact && pill != null) ...<Widget>[
                    const SizedBox(height: 8),
                    pill!,
                  ],
                ],
              ),
            ),
            if (!compact && pill != null) ...<Widget>[
              const SizedBox(width: 16),
              pill!,
            ],
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
