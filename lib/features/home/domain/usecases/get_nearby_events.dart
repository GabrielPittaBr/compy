import 'package:latlong2/latlong.dart';

import '../../../../core/constants/app_geo.dart';
import '../../../../shared/models/event.dart';

/// Recorta os eventos pelo raio em volta de [center] e ordena por distância
/// crescente (RF03 — proximidade real).
///
/// É conta pura, sobre o lote já lido: quando a posição melhora, a lista se
/// refaz sem nova consulta ao Firestore. Futuras regras de matchmaking (nível
/// e interesses) entram aqui, sem vazar para a UI.
class GetNearbyEvents {
  const GetNearbyEvents();

  static const Distance _distance = Distance();

  List<Event> call(
    List<Event> events,
    LatLng center, {
    double radiusKm = AppGeo.nearbyRadiusKm,
  }) {
    final nearby = <({Event event, double km})>[];
    for (final event in events) {
      final km =
          _distance.as(LengthUnit.Kilometer, center, event.coordinates);
      if (km <= radiusKm) nearby.add((event: event, km: km));
    }
    nearby.sort((a, b) => a.km.compareTo(b.km));
    return <Event>[for (final e in nearby) e.event];
  }
}
