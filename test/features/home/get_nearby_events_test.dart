import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mvp_compy/core/constants/app_geo.dart';
import 'package:mvp_compy/features/home/domain/usecases/get_nearby_events.dart';
import 'package:mvp_compy/shared/models/event.dart';
import 'package:mvp_compy/shared/models/skill_level.dart';
import 'package:mvp_compy/shared/models/sport.dart';
import 'package:mvp_compy/shared/models/user_summary.dart';

/// Um grau de latitude tem cerca de 111 km.
Event _a(double km) => Event(
      id: '${km}km',
      title: 'Treino',
      sport: Sport.futebol,
      location: 'Taquara',
      coordinates: LatLng(
        AppGeo.taquaraCenter.latitude + km / 111,
        AppGeo.taquaraCenter.longitude,
      ),
      dateTime: DateTime(2026, 10, 31, 15),
      durationMinutes: 90,
      skillLevel: SkillLevel.todos,
      totalSpots: 10,
      remainingSpots: 4,
      bannerUrl: '',
      creator:
          const UserSummary(id: 'u', name: 'Ana', handle: '@ana', avatarUrl: ''),
    );

void main() {
  const getNearbyEvents = GetNearbyEvents();

  test('ordena do mais perto para o mais longe', () {
    final events = <Event>[_a(7), _a(1), _a(4)];
    expect(
      getNearbyEvents(events, AppGeo.taquaraCenter).map((e) => e.id),
      <String>['1.0km', '4.0km', '7.0km'],
    );
  });

  test('deixa de fora o que passa do raio', () {
    final events = <Event>[_a(3), _a(AppGeo.nearbyRadiusKm + 5)];
    expect(
      getNearbyEvents(events, AppGeo.taquaraCenter).map((e) => e.id),
      <String>['3.0km'],
    );
  });
}
