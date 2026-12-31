import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:latlong2/latlong.dart';
import 'package:mvp_compy/core/providers/clock_providers.dart';
import 'package:mvp_compy/features/auth/domain/entities/auth_user.dart';
import 'package:mvp_compy/features/auth/presentation/providers/auth_providers.dart';
import 'package:mvp_compy/features/home/data/repositories/home_repository_impl.dart';
import 'package:mvp_compy/features/home/presentation/pages/home_page.dart';
import 'package:mvp_compy/features/home/presentation/providers/home_providers.dart';
import 'package:mvp_compy/features/notifications/presentation/providers/notifications_providers.dart';
import 'package:mvp_compy/features/profile/presentation/providers/profile_providers.dart';
import 'package:mvp_compy/shared/models/event.dart';
import 'package:mvp_compy/shared/models/skill_level.dart';
import 'package:mvp_compy/shared/models/sport.dart';
import 'package:mvp_compy/shared/models/user_summary.dart';
import 'package:mvp_compy/shared/widgets/event_card.dart';

import '../../support/fake_gps.dart';

final _agora = DateTime(2026, 10, 29, 10);
const _ana = UserSummary(id: 'ana', name: 'Ana', handle: '@ana', avatarUrl: '');

/// Tempo de resposta do Firestore nestes testes.
const _firestore = Duration(milliseconds: 300);

Event _evento(String id, {double latitude = -29.65}) => Event(
      id: id,
      title: 'Treino $id',
      sport: Sport.futebol,
      location: 'Taquara',
      coordinates: LatLng(latitude, -50.78),
      dateTime: _agora.add(const Duration(hours: 3)),
      durationMinutes: 90,
      skillLevel: SkillLevel.todos,
      totalSpots: 10,
      remainingSpots: 4,
      bannerUrl: '',
      creator: _ana,
    );

class _Repositorio extends HomeRepositoryImpl {
  _Repositorio(this.events) : super(null);

  final List<Event> events;
  int reads = 0;

  @override
  Future<List<Event>> fetchOpenEvents() async {
    reads++;
    await Future<void>.delayed(_firestore);
    return events;
  }
}

Future<_Repositorio> _abrir(
  WidgetTester tester,
  FakeGps gps,
  List<Event> events,
) async {
  gps.install();
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // O mapa e as fotos pedem rede, que não existe no teste.
  final previousError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.library != 'image resource service') {
      previousError?.call(details);
    }
  };
  addTearDown(() => FlutterError.onError = previousError);

  final repository = _Repositorio(events);
  final container = ProviderContainer(
    overrides: <Override>[
      clockProvider.overrideWithValue(() => _agora),
      nowProvider.overrideWith((ref) => Stream<DateTime>.value(_agora)),
      authStateProvider.overrideWith(
        (ref) => Stream<AuthUser?>.value(
          const AuthUser(
            uid: 'ana',
            email: '',
            displayName: 'Ana',
            hasUsername: true,
            hasFavoriteSports: true,
          ),
        ),
      ),
      currentUserSummaryProvider.overrideWith((ref) async => _ana),
      greetingNameProvider.overrideWithValue('Ana'),
      categoriesProvider.overrideWithValue(const []),
      unreadNotificationsCountProvider.overrideWithValue(0),
      homeRepositoryProvider.overrideWithValue(repository),
    ],
  );
  addTearDown(container.dispose);
  // Como no app: a Home só abre depois que o login foi resolvido.
  container.listen(authStateProvider, (_, __) {});
  await tester.pump();

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: HomePage()),
    ),
  );
  return repository;
}

List<String> _titulos(WidgetTester tester) => <String>[
      for (final card in tester.widgetList<EventCard>(find.byType(EventCard)))
        card.event.id,
    ];

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('os eventos aparecem sem esperar o GPS', (tester) async {
    final gps = FakeGps(current: const LatLng(-29.65, -50.78));
    await _abrir(tester, gps, <Event>[_evento('a')]);

    await tester.pump(_firestore);
    await tester.pump();

    expect(_titulos(tester), <String>['a']);
    await tester.pump(gps.fixDelay);
  });

  testWidgets('a posição do GPS só reordena a lista, sem ler de novo',
      (tester) async {
    // Norte e sul de Taquara; o GPS acorda no norte.
    final gps = FakeGps(
      last: const LatLng(-29.69, -50.78),
      current: const LatLng(-29.61, -50.78),
    );
    final repository = await _abrir(tester, gps, <Event>[
      _evento('norte', latitude: -29.61),
      _evento('sul', latitude: -29.69),
    ]);

    await tester.pump(_firestore);
    await tester.pump();
    expect(_titulos(tester), <String>['sul', 'norte']);

    await tester.pump(gps.fixDelay);
    await tester.pump();
    expect(_titulos(tester), <String>['norte', 'sul']);
    expect(repository.reads, 1);
  });

  testWidgets('monta só os cards perto da tela', (tester) async {
    final gps = FakeGps(last: const LatLng(-29.65, -50.78));
    await _abrir(tester, gps, <Event>[
      for (var i = 0; i < 50; i++) _evento('$i'),
    ]);

    await tester.pump(_firestore);
    await tester.pump();

    final built = find.byType(EventCard, skipOffstage: false).evaluate().length;
    expect(built, inInclusiveRange(1, 15));
    await tester.pump(gps.fixDelay);
  });
}
