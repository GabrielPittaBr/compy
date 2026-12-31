import 'package:compy_admin/core/text/admin_dates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('data e hora no horário de quem olha', () {
    final local = DateTime(2026, 5, 3, 14, 5);

    expect(adminDateTimeLabel(local), '03/05/2026 às 14:05');
    // O Firestore e as Functions devolvem o mesmo instante em UTC.
    expect(adminDateTimeLabel(local.toUtc()), '03/05/2026 às 14:05');
    expect(adminTimeLabel(local.toUtc()), '14:05');
  });

  test('sem data, o recado da tela', () {
    expect(adminDateTimeLabel(null), 'Não informado');
    expect(adminDateTimeLabel(null, missing: '—'), '—');
  });
}
