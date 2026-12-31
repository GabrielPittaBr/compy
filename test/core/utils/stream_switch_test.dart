import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mvp_compy/core/utils/stream_switch.dart';

void main() {
  test('o valor novo cancela o stream do anterior', () async {
    final fonte = StreamController<String>();
    final internos = <String, StreamController<String>>{
      'a': StreamController<String>(),
      'b': StreamController<String>(),
    };
    final emitidos = <String>[];
    fonte.stream
        .switchMap((valor) => internos[valor]!.stream)
        .listen(emitidos.add);

    fonte.add('a');
    await pumpEventQueue();
    internos['a']!.add('a1');
    await pumpEventQueue();
    fonte.add('b');
    await pumpEventQueue();
    internos['a']!.add('a2');
    internos['b']!.add('b1');
    await pumpEventQueue();

    expect(emitidos, <String>['a1', 'b1']);
    expect(internos['a']!.hasListener, isFalse);
  });

  test('fecha só depois da fonte e do último interno', () async {
    final fonte = StreamController<int>();
    final interno = StreamController<int>();
    var fechou = false;
    fonte.stream
        .switchMap((_) => interno.stream)
        .listen((_) {}, onDone: () => fechou = true);

    fonte.add(1);
    await fonte.close();
    await pumpEventQueue();
    expect(fechou, isFalse);

    await interno.close();
    await pumpEventQueue();
    expect(fechou, isTrue);
  });

  test('erros da fonte e do interno passam adiante', () async {
    final fonte = StreamController<int>();
    final erros = <Object>[];
    fonte.stream
        .switchMap((valor) => Stream<int>.error('interno'))
        .listen((_) {}, onError: erros.add);

    fonte.add(1);
    await pumpEventQueue();
    fonte.addError('fonte');
    await pumpEventQueue();
    expect(erros, <Object>['interno', 'fonte']);
  });

  test('falha do stream abandonado não aparece nem segura o próximo', () async {
    final leitura = Completer<int>();
    Stream<int> ler(int valor) async* {
      yield valor == 1 ? await leitura.future : valor;
    }

    final fonte = StreamController<int>();
    final emitidos = <Object>[];
    fonte.stream.switchMap(ler).listen(emitidos.add, onError: emitidos.add);
    fonte.add(1);
    await pumpEventQueue();
    fonte.add(2);
    await pumpEventQueue();
    expect(emitidos, <Object>[2]);

    // Sem o `ignore()` do cancelamento, este erro derrubaria o teste.
    leitura.completeError(StateError('sem rede'));
    await pumpEventQueue();
    expect(emitidos, <Object>[2]);
  });

  test('cancelar solta a fonte e o interno', () async {
    final fonte = StreamController<int>();
    final interno = StreamController<int>();
    final assinatura =
        fonte.stream.switchMap((_) => interno.stream).listen((_) {});
    fonte.add(1);
    await pumpEventQueue();

    await assinatura.cancel();
    expect(fonte.hasListener, isFalse);
    expect(interno.hasListener, isFalse);
  });
}
