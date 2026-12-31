import 'dart:async';

/// Troca o stream interno a cada valor novo, cancelando o anterior.
///
/// O `asyncMap` e o `asyncExpand` do Dart seguram o próximo valor até o
/// anterior terminar, e o `switchMap` do rxdart espera o cancelamento, que num
/// `async*` só termina com a leitura em curso. Aqui o valor novo vale na hora.
extension StreamSwitch<T> on Stream<T> {
  Stream<R> switchMap<R>(Stream<R> Function(T value) convert) {
    StreamSubscription<T>? outer;
    StreamSubscription<R>? inner;
    var outerDone = false;
    late final StreamController<R> controller;

    void closeIfDone() {
      if (outerDone && inner == null) controller.close();
    }

    // O que o stream abandonado ainda fizer, inclusive falhar, não interessa.
    void dropInner() => inner?.cancel().ignore();

    controller = StreamController<R>(
      onListen: () {
        outer = listen(
          (value) {
            dropInner();
            inner = convert(value).listen(
              controller.add,
              onError: controller.addError,
              onDone: () {
                inner = null;
                closeIfDone();
              },
            );
          },
          onError: controller.addError,
          onDone: () {
            outerDone = true;
            closeIfDone();
          },
        );
      },
      onCancel: () {
        dropInner();
        return outer?.cancel();
      },
    );
    return controller.stream;
  }
}
