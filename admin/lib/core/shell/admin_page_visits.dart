import 'package:flutter/widgets.dart';

/// Avisa a página cada vez que ela entra na tela.
///
/// As seções do painel continuam abertas enquanto a pessoa passa por outras.
/// É aqui que cada página lê os dados na primeira visita e os atualiza nas
/// seguintes; escondida atrás de um detalhe ou de outra seção, não lê nada.
mixin AdminPageVisits<T extends StatefulWidget> on State<T> {
  bool _visible = false;
  bool _visited = false;

  /// [returning] é `false` só na primeira visita.
  void onVisit({required bool returning});

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // O Flutter desliga os tickers do que está coberto: a seção que não é a
    // atual e a lista por baixo de um detalhe.
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && !_visible) {
      final returning = _visited;
      _visited = true;
      onVisit(returning: returning);
    }
    _visible = visible;
  }
}
