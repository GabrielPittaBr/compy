import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mvp_compy/core/constants/app_geo.dart';
import 'package:mvp_compy/core/providers/location_providers.dart';

import '../../support/fake_gps.dart';

const _ultima = LatLng(-29.66, -50.79);
const _atual = LatLng(-29.64, -50.77);

/// Tudo o que o provider emitiu até [ate], em tempo virtual.
Future<List<LatLng>> _emissoes(WidgetTester tester, FakeGps gps,
    {Duration ate = const Duration(seconds: 15)}) async {
  gps.install();
  final container = ProviderContainer();
  addTearDown(container.dispose);
  final emitidas = <LatLng>[];
  container.listen(userPositionProvider, (_, next) {
    final value = next.valueOrNull;
    if (value != null) emitidas.add(value);
  });
  await tester.pump(ate);
  await tester.pump();
  return emitidas;
}

void main() {
  testWidgets('emite a última posição conhecida na hora, sem esperar o GPS',
      (tester) async {
    final gps = FakeGps(last: _ultima, current: _atual);
    expect(
      await _emissoes(tester, gps, ate: const Duration(milliseconds: 100)),
      <LatLng>[_ultima],
    );
    await tester.pump(gps.fixDelay);
  });

  testWidgets('troca pela posição do GPS quando ela chega', (tester) async {
    expect(
      await _emissoes(tester, FakeGps(last: _ultima, current: _atual)),
      <LatLng>[_ultima, _atual],
    );
  });

  testWidgets('GPS mudo fica na última conhecida, sem pular para o centro',
      (tester) async {
    expect(await _emissoes(tester, FakeGps(last: _ultima)), <LatLng>[_ultima]);
  });

  testWidgets('sem nenhuma posição cai no centro de Taquara', (tester) async {
    expect(
      await _emissoes(tester, FakeGps()),
      <LatLng>[AppGeo.taquaraCenter],
    );
  });

  testWidgets('sem permissão não toca no GPS', (tester) async {
    final gps = FakeGps(last: _ultima, current: _atual, granted: false);
    expect(await _emissoes(tester, gps), <LatLng>[AppGeo.taquaraCenter]);
    expect(gps.reads, 0);
  });
}
