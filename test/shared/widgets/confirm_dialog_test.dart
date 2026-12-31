import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mvp_compy/core/constants/app_strings.dart';
import 'package:mvp_compy/shared/widgets/confirm_dialog.dart';

/// Abre a pergunta e devolve onde a resposta vai parar.
Future<List<bool>> _perguntar(WidgetTester tester, ConfirmTone tone) async {
  final respostas = <bool>[];
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () async => respostas.add(await confirmAction(
          context,
          title: 'Encerrar?',
          body: 'Não dá para voltar atrás.',
          confirm: 'Encerrar',
          tone: tone,
        )),
        child: const Text('abrir'),
      ),
    ),
  ));
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return respostas;
}

void main() {
  for (final tone in ConfirmTone.values) {
    testWidgets('confirmar devolve true (${tone.name})', (tester) async {
      final respostas = await _perguntar(tester, tone);
      await tester.tap(find.text('Encerrar'));
      await tester.pumpAndSettle();

      expect(respostas, <bool>[true]);
    });
  }

  testWidgets('cancelar devolve false', (tester) async {
    final respostas = await _perguntar(tester, ConfirmTone.destructive);
    await tester.tap(find.text(AppStrings.commonCancel));
    await tester.pumpAndSettle();

    expect(respostas, <bool>[false]);
  });

  testWidgets('tocar fora do diálogo conta como não', (tester) async {
    final respostas = await _perguntar(tester, ConfirmTone.destructive);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(respostas, <bool>[false]);
  });
}
