import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mvp_compy/core/constants/app_strings.dart';
import 'package:mvp_compy/shared/widgets/load_more.dart';

void main() {
  testWidgets('pede a próxima página só perto do fim', (tester) async {
    var pedidos = 0;
    // 600 px visíveis de 2.000: o fim da rolagem é 1.400, e o pedido começa
    // 200 px antes.
    await tester.pumpWidget(MaterialApp(
      home: LoadMoreOnScroll(
        onLoadMore: () => pedidos++,
        child: ListView(
          children: const <Widget>[SizedBox(height: 2000, width: 10)],
        ),
      ),
    ));

    await tester.drag(find.byType(ListView), const Offset(0, -1100));
    await tester.pump();
    expect(pedidos, 0);

    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pump();
    expect(pedidos, greaterThan(0));
  });

  testWidgets('o rodapé mostra a espera e, na falha, deixa tentar de novo',
      (tester) async {
    var tentativas = 0;
    await tester.pumpWidget(const MaterialApp(home: LoadMoreFooter()));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpWidget(MaterialApp(
      home: LoadMoreFooter(
        error: 'Não foi possível carregar mais.',
        onRetry: () => tentativas++,
      ),
    ));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Não foi possível carregar mais.'), findsOneWidget);

    await tester.tap(find.text(AppStrings.commonRetry));
    expect(tentativas, 1);
  });
}
