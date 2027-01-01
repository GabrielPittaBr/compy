import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mvp_compy/shared/widgets/app_sheet.dart';

/// Abre a folha com [options] e devolve onde a escolha vai parar.
Future<List<int?>> _escolher(
  WidgetTester tester,
  List<SheetOption<int>> options,
) async {
  final escolhas = <int?>[];
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () async => escolhas.add(
            await pickFromSheet<int>(context, options, empty: 'Nada aqui.'),
          ),
          child: const Text('abrir'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return escolhas;
}

void main() {
  const options = <SheetOption<int>>[
    SheetOption<int>(60, '1h', selected: true),
    SheetOption<int>(90, '1h30', detail: 'mais longo'),
  ];

  testWidgets('devolve o valor da linha tocada e marca o atual',
      (tester) async {
    final escolhas = await _escolher(tester, options);
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, '1h'),
        matching: find.byIcon(Icons.check),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('mais longo'));
    await tester.pumpAndSettle();

    expect(escolhas, <int?>[90]);
  });

  testWidgets('fechar sem escolher devolve null', (tester) async {
    final escolhas = await _escolher(tester, options);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(escolhas, <int?>[null]);
  });

  testWidgets('sem opções mostra o recado', (tester) async {
    await _escolher(tester, const <SheetOption<int>>[]);

    expect(find.text('Nada aqui.'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
  });
}
