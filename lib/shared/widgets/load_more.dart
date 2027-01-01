import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';

/// Pede a próxima página quando faltam cerca de 200 px para o fim da rolagem.
///
/// [onLoadMore] é chamado várias vezes enquanto a pessoa rola perto do fim:
/// quem ignora o pedido repetido é o controller da lista.
class LoadMoreOnScroll extends StatelessWidget {
  const LoadMoreOnScroll({
    required this.onLoadMore,
    required this.child,
    super.key,
  });

  static const double _distance = 200;

  final VoidCallback onLoadMore;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        final metrics = notification.metrics;
        if (metrics.pixels >= metrics.maxScrollExtent - _distance) onLoadMore();
        return false;
      },
      child: child,
    );
  }
}

/// Ponta de uma lista paginada enquanto há mais a buscar: o indicador de
/// carregamento ou, quando a última busca falhou, o [error] com "Tentar
/// novamente".
class LoadMoreFooter extends StatelessWidget {
  const LoadMoreFooter({this.error, this.onRetry, super.key});

  /// `null` enquanto a página está a caminho.
  final String? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: error == null
          ? const Center(
              child: SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : Column(
              children: <Widget>[
                Text(error!),
                TextButton(
                  onPressed: onRetry,
                  child: const Text(AppStrings.commonRetry),
                ),
              ],
            ),
    );
  }
}
