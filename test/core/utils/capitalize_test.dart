import 'package:flutter_test/flutter_test.dart';
import 'package:mvp_compy/core/utils/capitalize.dart';

void main() {
  test('só a primeira letra muda', () {
    expect(capitalize('sábado, 3 de Maio'), 'Sábado, 3 de Maio');
    expect(capitalize('água'), 'Água');
    expect(capitalize('5x5 na praça'), '5x5 na praça');
    expect(capitalize(''), '');
  });
}
