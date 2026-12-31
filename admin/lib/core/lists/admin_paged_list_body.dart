import 'package:flutter/material.dart';

import '../widgets/admin_feedback.dart';
import 'admin_paged_list.dart';

/// Corpo de uma lista paginada: carregando, falha, sem conexão, vazia ou os
/// itens com o botão que traz mais.
class AdminPagedListBody<T> extends StatelessWidget {
  const AdminPagedListBody({
    required this.state,
    required this.singular,
    required this.plural,
    required this.loadingLabel,
    required this.itemBuilder,
    required this.empty,
    required this.onRetry,
    required this.onLoadMore,
    this.skeletonLeading,
    this.offlineBanner = const AdminOfflineBanner(),
    super.key,
  });

  final AdminPagedState<T> state;

  /// Como as mensagens chamam os itens: "evento" e "eventos".
  final String singular;
  final String plural;
  final String loadingLabel;
  final Widget Function(T item) itemBuilder;
  final Widget empty;
  final VoidCallback onRetry;
  final VoidCallback onLoadMore;
  final Widget? skeletonLeading;
  final Widget offlineBanner;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      if (state.isFromCache && !state.isOfflineWithoutCache) ...<Widget>[
        const SizedBox(height: 12),
        offlineBanner,
      ],
      const SizedBox(height: 16),
      if (state.items.isEmpty) _withoutItems() else ..._withItems(),
    ],
  );

  Widget _withoutItems() {
    if (state.isLoading) {
      return AdminListSkeleton(label: loadingLabel, leading: skeletonLeading);
    }
    if (state.error != null) {
      return AdminLoadError(
        message: 'Não foi possível carregar os $plural.',
        onRetry: onRetry,
      );
    }
    if (state.isOfflineWithoutCache) {
      return AdminLoadError(
        message: 'Sem conexão e nenhum $singular salvo neste navegador.',
        onRetry: onRetry,
      );
    }
    return empty;
  }

  List<Widget> _withItems() => <Widget>[
    if (state.error != null) AdminInlineError(onRetry: onRetry),
    Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          for (final (index, item) in state.items.indexed) ...<Widget>[
            if (index > 0) const Divider(),
            itemBuilder(item),
          ],
        ],
      ),
    ),
    if (state.isLoadingMore)
      const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      )
    else if (state.hasMore)
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Center(
          child: OutlinedButton(
            onPressed: onLoadMore,
            child: Text('Carregar mais $plural'),
          ),
        ),
      ),
  ];
}
