import 'dart:async';

import 'package:compy_admin/core/lists/admin_paged_list.dart';
import 'package:compy_admin/core/routing/admin_router.dart';
import 'package:compy_admin/core/theme/admin_theme.dart';
import 'package:compy_admin/features/auth/presentation/admin_auth_feature.dart';
import 'package:compy_admin/features/dashboard/data/admin_dashboard_repository.dart';
import 'package:compy_admin/features/events/data/admin_events_repository.dart';
import 'package:compy_admin/features/places/data/admin_places_repository.dart';
import 'package:compy_admin/features/reports/data/admin_reports_repository.dart';
import 'package:compy_admin/features/users/data/admin_users_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('voltar do detalhe mostra a lista na hora e depois a atualiza', (
    tester,
  ) async {
    final panel = await _Panel.open(tester, '/events');
    expect(panel.events.pagesRead, 1);

    await tester.tap(find.text('Evento 0'));
    await tester.pumpAndSettle();
    expect(find.text('Detalhes do Evento'), findsOneWidget);
    expect(panel.events.pagesRead, 1, reason: 'escondida, não lê nada');

    panel.events
      ..answer = Completer<void>()
      ..titlePrefix = 'Novo';
    await tester.tap(find.byTooltip('Voltar para Eventos'));
    await tester.pumpAndSettle();
    expect(find.text('Evento 0'), findsOneWidget);
    expect(panel.events.pagesRead, 2);

    panel.events.answer!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Evento 0'), findsNothing);
    expect(find.text('Novo 0'), findsOneWidget);
  });

  testWidgets('a volta mantém as páginas abertas, a rolagem e os filtros', (
    tester,
  ) async {
    final panel = await _Panel.open(tester, '/events');
    await tester.enterText(find.byType(TextField), 'fut');
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    await _reveal(tester, find.text('Carregar mais eventos'));
    await tester.tap(find.text('Carregar mais eventos'));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('Evento 39'));
    final position = tester.getTopLeft(find.text('Evento 39'));
    panel.events.pagesRead = 0;

    await panel.openSection(tester, 'Usuários');
    await panel.openSection(tester, 'Eventos');

    expect(tester.getTopLeft(find.text('Evento 39')), position);
    expect(panel.events.pagesRead, 2, reason: 'relê as duas páginas abertas');
    expect(panel.events.lastFilters.titlePrefix, 'fut');
  });

  testWidgets('cada seção só lê quando é aberta', (tester) async {
    final panel = await _Panel.open(tester, '/dashboard');
    expect(panel.dashboard.reads, 1);
    expect(panel.events.pagesRead, 0);
    expect(panel.users.pagesRead, 0);
    expect(panel.reports.reads, 0);

    await panel.openSection(tester, 'Denúncias');
    expect(panel.reports.reads, 1);
    expect(panel.dashboard.reads, 1);
  });

  testWidgets('os números do painel ficam até os novos chegarem', (
    tester,
  ) async {
    final panel = await _Panel.open(tester, '/dashboard');
    expect(find.text('7'), findsOneWidget);

    await panel.openSection(tester, 'Eventos');
    panel.dashboard
      ..answer = Completer<void>()
      ..profileCount = 8;
    await panel.openSection(tester, 'Dashboard');
    expect(find.text('7'), findsOneWidget);

    panel.dashboard.answer!.complete();
    await tester.pumpAndSettle();
    expect(find.text('8'), findsOneWidget);
  });

  testWidgets('a fila de denúncias volta com a lista e a atualiza', (
    tester,
  ) async {
    final panel = await _Panel.open(tester, '/reports');
    expect(find.textContaining('detalhe 1'), findsOneWidget);

    await panel.openSection(tester, 'Eventos');
    panel.reports
      ..answer = Completer<void>()
      ..details = 'detalhe 2';
    await panel.openSection(tester, 'Denúncias');
    expect(find.textContaining('detalhe 1'), findsOneWidget);

    panel.reports.answer!.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('detalhe 2'), findsOneWidget);
  });

  testWidgets('depois da consulta exata, a volta é para a lista de usuários', (
    tester,
  ) async {
    final panel = await _Panel.open(tester, '/users');
    await tester.tap(find.text('Nome'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('UID').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'u-3');
    await tester.tap(find.text('Buscar'));
    await tester.pumpAndSettle();
    expect(find.text('Detalhes do Usuário'), findsOneWidget);
    expect(panel.users.detailsRead, 0, reason: 'a consulta já trouxe tudo');

    await tester.tap(find.byTooltip('Voltar para Usuários'));
    await tester.pumpAndSettle();
    expect(find.text('Pessoa 0'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'u-3'), findsNothing);
  });

  testWidgets('o detalhe lê de novo quando se volta a ele por outra seção', (
    tester,
  ) async {
    final panel = await _Panel.open(tester, '/events/evt-1');
    expect(panel.events.detailsRead, <String>['evt-1']);

    panel.router.go('/users/u-1');
    await tester.pumpAndSettle();
    expect(panel.users.detailsRead, 1);
    panel.router.go('/events/evt-1');
    await tester.pumpAndSettle();
    expect(panel.events.detailsRead, <String>['evt-1', 'evt-1']);

    // O detalhe de um evento, ainda aberto, não pode virar o de outro.
    panel.router.go('/users/u-1');
    await tester.pumpAndSettle();
    panel.router.go('/events/evt-2');
    await tester.pumpAndSettle();
    expect(panel.events.detailsRead.last, 'evt-2');
    expect(find.text('Detalhe de evt-2'), findsOneWidget);
    expect(find.text('Detalhe de evt-1'), findsNothing);
  });

  testWidgets('o endereço com status vale também numa seção já aberta', (
    tester,
  ) async {
    final panel = await _Panel.open(tester, '/places');
    expect(panel.places.lastFilters.status, AdminPlaceStatusFilter.all);

    panel.router.go('/places?status=inactive');
    await tester.pumpAndSettle();
    expect(panel.places.lastFilters.status, AdminPlaceStatusFilter.inactive);

    // Sem status no endereço, vale o que a pessoa escolheu.
    await tester.tap(find.text('Limpar filtros'));
    await tester.pumpAndSettle();
    await panel.openSection(tester, 'Eventos');
    await panel.openSection(tester, 'Locais');
    expect(panel.places.lastFilters.status, AdminPlaceStatusFilter.all);

    await panel.openSection(tester, 'Dashboard');
    panel.router.go('/places?status=inactive');
    await tester.pumpAndSettle();
    expect(panel.places.lastFilters.status, AdminPlaceStatusFilter.inactive);
  });

  testWidgets('sair do painel descarta o que as seções guardavam', (
    tester,
  ) async {
    final panel = await _Panel.open(tester, '/events');
    await panel.openSection(tester, 'Dashboard');
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    expect(find.text('Evento 0', skipOffstage: false), findsNothing);

    panel.gateway.signedIn = true;
    await panel.auth.signIn(email: 'b', password: 'c');
    panel.events.answer = Completer<void>();
    panel.router.go('/events');
    // O esqueleto anima sem parar: não dá para esperar a tela assentar.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Evento 0'), findsNothing);
    panel.events.answer!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Evento 0'), findsOneWidget);
  });
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

/// O painel inteiro, numa janela de computador, sobre repositórios de teste.
class _Panel {
  _Panel._(this.gateway, this.auth);

  final _Gateway gateway;
  final AdminAuthController auth;
  final _Dashboard dashboard = _Dashboard();
  final _Events events = _Events();
  final _Places places = _Places();
  final _Users users = _Users();
  final _Reports reports = _Reports();
  late final GoRouter router;

  static Future<_Panel> open(WidgetTester tester, String location) async {
    tester.view
      ..physicalSize = const Size(1280, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final gateway = _Gateway();
    final panel = _Panel._(gateway, AdminAuthController(gateway));
    await panel.auth.start();
    panel.router = createAdminRouter(
      authController: panel.auth,
      initialLocation: location,
      dashboardRepository: panel.dashboard,
      eventsRepository: panel.events,
      placesRepository: panel.places,
      usersRepository: panel.users,
      reportsRepository: panel.reports,
    );
    addTearDown(() {
      panel.router.dispose();
      panel.auth.dispose();
    });
    await tester.pumpWidget(
      MaterialApp.router(theme: AdminTheme.light, routerConfig: panel.router),
    );
    await tester.pumpAndSettle();
    return panel;
  }

  Future<void> openSection(WidgetTester tester, String label) async {
    // O menu vem antes do conteúdo na árvore.
    await tester.tap(find.text(label).first);
    await tester.pumpAndSettle();
  }
}

class _Gateway extends Fake implements AdminAuthGateway {
  bool signedIn = true;

  @override
  Stream<void> get authStateChanges => const Stream<void>.empty();

  @override
  Future<AdminAuthCandidate?> refreshCurrentSession() async => signedIn
      ? const AdminAuthCandidate(
          uid: 'admin-uid',
          email: 'admin@compy.app',
          emailVerified: true,
          providerIds: <String>{'password'},
          claims: <String, Object?>{'admin': true},
        )
      : null;

  @override
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> signOut() async => signedIn = false;

  @override
  Future<void> useSessionPersistence() async {}
}

/// Responde na hora, ou quando [answer] for completado.
mixin _Held {
  Completer<void>? answer;

  Future<void> arrive() async => answer?.future;
}

class _Dashboard with _Held implements AdminDashboardRepository {
  int reads = 0;
  int profileCount = 7;

  @override
  Future<AdminDashboardMetrics> loadMetrics() async {
    reads++;
    await arrive();
    return AdminDashboardMetrics(
      profileCount: profileCount,
      activePlaceCount: 100,
      inactivePlaceCount: 200,
      eventCount: 300,
      upcomingEventCount: 400,
    );
  }
}

class _Page implements AdminPageCursor {
  const _Page(this.start);

  final int start;
}

class _Events extends Fake with _Held implements AdminEventsRepository {
  int pagesRead = 0;
  String titlePrefix = 'Evento';
  AdminEventsFilters lastFilters = const AdminEventsFilters();
  final List<String> detailsRead = <String>[];

  AdminEventRecord _event(String id, String title) => AdminEventRecord(
    id: id,
    title: title,
    sport: 'futebol',
    skillLevel: '',
    startsAt: DateTime(2030),
    endsAt: DateTime(2030, 1, 1, 1),
    location: 'Taquara',
    placeId: null,
    placeName: null,
    placeAddress: null,
    totalSpots: 10,
    remainingSpots: 5,
    organizer: null,
    participants: const <AdminEventPerson>[],
    description: '',
    endedAt: null,
    endedAutomatically: false,
    ratedByCount: 0,
  );

  @override
  Future<AdminListPage<AdminEventRecord>> searchEvents(
    AdminEventsFilters filters, {
    AdminPageCursor? after,
  }) async {
    pagesRead++;
    lastFilters = filters;
    await arrive();
    final start = after is _Page ? after.start : 0;
    return AdminListPage<AdminEventRecord>(
      items: <AdminEventRecord>[
        for (var i = start; i < start + 20; i++)
          _event('evt-$i', '$titlePrefix $i'),
      ],
      cursor: start == 0 ? const _Page(20) : null,
      isFromCache: false,
    );
  }

  @override
  Future<AdminEventRecord?> loadEvent(String id) async {
    detailsRead.add(id);
    return _event(id, 'Detalhe de $id');
  }

  @override
  Future<List<AdminEventRecord>> loadOrganizedBy(
    String uid, {
    int limit = 10,
  }) async => const <AdminEventRecord>[];
}

class _Places extends Fake implements AdminPlacesRepository {
  AdminPlacesFilters lastFilters = const AdminPlacesFilters();

  @override
  Stream<AdminListPage<AdminPlaceSummary>> watchPage(
    AdminPlacesFilters filters, {
    AdminPageCursor? after,
  }) {
    lastFilters = filters;
    return Stream<AdminListPage<AdminPlaceSummary>>.value(
      const AdminListPage<AdminPlaceSummary>(
        items: <AdminPlaceSummary>[],
        cursor: null,
        isFromCache: false,
      ),
    );
  }
}

class _Users extends Fake implements AdminUsersRepository {
  int pagesRead = 0;
  int detailsRead = 0;

  AdminUserProfile _profile(String uid, String name) => AdminUserProfile(
    uid: uid,
    name: name,
    handle: '@$uid',
    avatarUrl: '',
    favoriteSports: const <String>[],
  );

  AdminUserDetailsResult _details(String uid) => AdminUserDetailsResult(
    uid: uid,
    profile: _profile(uid, 'Pessoa'),
    auth: null,
    profileNotFound: false,
    profileUnavailable: false,
    profileFromCache: false,
    authNotFound: true,
    authUnavailable: false,
  );

  @override
  Future<AdminListPage<AdminUserListItem>> searchProfiles(
    AdminUserSearchType type,
    String query, {
    AdminPageCursor? after,
  }) async {
    pagesRead++;
    return AdminListPage<AdminUserListItem>(
      items: <AdminUserListItem>[
        AdminUserListItem(
          profile: _profile('u-0', 'Pessoa 0'),
          authState: AdminUserAuthState.active,
        ),
      ],
      cursor: null,
      isFromCache: false,
    );
  }

  @override
  Future<AdminUserDetailsResult?> findExact(
    AdminUserSearchType type,
    String query,
  ) async => _details(query);

  @override
  Future<AdminUserDetailsResult> loadDetails(String uid) async {
    detailsRead++;
    return _details(uid);
  }
}

class _Reports extends Fake with _Held implements AdminReportsRepository {
  int reads = 0;
  String details = 'detalhe 1';

  @override
  Future<List<AdminReport>> listOpen() async {
    reads++;
    await arrive();
    return <AdminReport>[
      AdminReport(
        id: 'r-1',
        reporterId: 'u-1',
        target: AdminReportTarget.values.first,
        targetId: 'u-2',
        targetUid: 'u-2',
        reason: 'other',
        details: details,
        priority: 1,
        status: 'open',
        createdAt: DateTime(2030),
      ),
    ];
  }
}
