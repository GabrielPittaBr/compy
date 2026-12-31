import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/admin_auth_feature.dart';
import '../../features/auth/presentation/admin_auth_screens.dart';
import '../../features/dashboard/data/admin_dashboard_repository.dart';
import '../../features/dashboard/presentation/admin_dashboard_page.dart';
import '../../features/events/data/admin_events_repository.dart';
import '../../features/events/presentation/admin_events_pages.dart';
import '../../features/places/data/admin_places_repository.dart';
import '../../features/places/presentation/admin_place_form_page.dart';
import '../../features/places/presentation/admin_places_page.dart';
import '../../features/reports/data/admin_reports_repository.dart';
import '../../features/reports/presentation/admin_reports_page.dart';
import '../../features/users/data/admin_users_repository.dart';
import '../../features/users/presentation/admin_users_pages.dart';
import '../shell/admin_shell.dart';

const _publicRoutes = <String>{'/login', '/unauthorized'};

String? _validatedAdminDestination(String? value) {
  if (value == null || value.isEmpty) return null;

  final uri = Uri.tryParse(value);
  if (uri == null ||
      uri.hasScheme ||
      uri.hasAuthority ||
      !uri.path.startsWith('/') ||
      uri.path.startsWith('//') ||
      uri.path.contains('\\') ||
      uri.pathSegments.any((segment) => segment == '.' || segment == '..')) {
    return null;
  }

  final path = uri.path;
  bool isDetails(String prefix) =>
      path.startsWith(prefix) &&
      path.substring(prefix.length).isNotEmpty &&
      !path.substring(prefix.length).contains('/');
  final isKnownProtectedRoute = path == '/dashboard' ||
      path == '/events' ||
      isDetails('/events/') ||
      path == '/places' ||
      path == '/places/new' ||
      isDetails('/places/') ||
      path == '/users' ||
      isDetails('/users/') ||
      path == '/reports';

  return isKnownProtectedRoute ? uri.toString() : null;
}

/// Rota que o navegador abriu, lida antes do primeiro `runApp`.
///
/// Na web, as telas de carregamento (um `MaterialApp` sem router) gravam `/`
/// na barra de endereço; sem guardar a URL original aqui, o deep link se perde
/// antes de o GoRouter existir. Fora das rotas do painel, retorna `null`.
String? adminInitialLocationFromUrl(Uri url) {
  final location = Uri(
    path: url.path,
    query: url.hasQuery ? url.query : null,
  ).toString();
  if (_publicRoutes.contains(url.path)) return location;
  return _validatedAdminDestination(location);
}

/// Decisão pura para testar redirecionamentos e deep links sem Firebase.
String? redirectForAdminRoute({
  required String location,
  required AdminAccessState accessState,
  String? requestedLocation,
}) {
  final isPublicRoute = _publicRoutes.contains(location);
  final returnDestination = _validatedAdminDestination(requestedLocation);
  final loginLocation = returnDestination == null
      ? '/login'
      : Uri(
          path: '/login',
          queryParameters: <String, String>{'from': returnDestination},
        ).toString();

  return switch (accessState) {
    AdminAccessState.authorized => isPublicRoute
        ? location == '/login'
              ? returnDestination ?? '/dashboard'
              : '/dashboard'
        : null,
    AdminAccessState.unauthorized =>
      location == '/unauthorized' ? null : '/unauthorized',
    AdminAccessState.signedOut ||
    AdminAccessState.loading => isPublicRoute
        ? null
        : loginLocation,
  };
}

GoRouter createAdminRouter({
  required AdminAuthController authController,
  String? initialLocation,
  AdminDashboardRepository? dashboardRepository,
  AdminEventsRepository? eventsRepository,
  AdminPlacesRepository? placesRepository,
  AdminUsersRepository? usersRepository,
  AdminReportsRepository? reportsRepository,
}) {
  // Criados uma vez e só quando a seção abre: os testes de tela não inicializam
  // o Firebase.
  late final events = eventsRepository ?? FirebaseAdminEventsRepository();
  late final places = placesRepository ?? FirebaseAdminPlacesRepository();
  late final users = usersRepository ?? FirebaseAdminUsersRepository();

  return GoRouter(
    initialLocation: initialLocation ?? '/dashboard',
    // Na web, a URL atual já pode ter sido trocada por `/` pelas telas de
    // carregamento; a rota capturada no início vale mais que ela.
    overridePlatformDefaultLocation: initialLocation != null,
    refreshListenable: authController,
    redirect: (context, state) {
      final location = state.uri.path;
      return redirectForAdminRoute(
        location: location,
        accessState: authController.state,
        requestedLocation: location == '/login'
            ? state.uri.queryParameters['from']
            : state.uri.toString(),
      );
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/login',
        builder: (context, state) =>
            AdminLoginScreen(controller: authController),
      ),
      GoRoute(
        path: '/unauthorized',
        builder: (context, state) =>
            AdminUnauthorizedScreen(controller: authController),
      ),
      // As seções continuam abertas enquanto se navega: voltar a uma delas
      // mostra na hora o que ela já tinha, com filtros e rolagem. Os detalhes
      // têm o id como chave para o de um item nunca virar o de outro.
      StatefulShellRoute.indexedStack(
        builder: (context, state, sections) => AdminShell(
          controller: authController,
          location: state.uri.path,
          child: sections,
        ),
        branches: <StatefulShellBranch>[
          _section(
            GoRoute(
              path: '/dashboard',
              builder: (context, state) =>
                  AdminDashboardPage(repository: dashboardRepository),
            ),
          ),
          _section(
            GoRoute(
              path: '/events',
              builder: (context, state) => AdminEventsPage(repository: events),
              routes: <RouteBase>[
                GoRoute(
                  path: ':id',
                  builder: (context, state) {
                    final id = state.pathParameters['id']!;
                    return AdminEventDetailsPage(
                      key: ValueKey<String>(id),
                      eventId: id,
                      repository: events,
                    );
                  },
                ),
              ],
            ),
          ),
          _section(
            GoRoute(
              path: '/places',
              builder: (context, state) => AdminPlacesPage(
                repository: places,
                requestedStatus:
                    state.uri.queryParameters['status'] == 'inactive'
                    ? AdminPlaceStatusFilter.inactive
                    : null,
              ),
              routes: <RouteBase>[
                GoRoute(
                  path: 'new',
                  builder: (context, state) =>
                      AdminPlaceFormPage(repository: places),
                ),
                GoRoute(
                  path: ':id',
                  builder: (context, state) {
                    final id = state.pathParameters['id']!;
                    return AdminPlaceFormPage(
                      key: ValueKey<String>(id),
                      placeId: id,
                      repository: places,
                    );
                  },
                ),
              ],
            ),
          ),
          _section(
            GoRoute(
              path: '/users',
              builder: (context, state) => AdminUsersPage(repository: users),
              routes: <RouteBase>[
                GoRoute(
                  path: ':uid',
                  builder: (context, state) {
                    final uid = state.pathParameters['uid']!;
                    final extra = state.extra;
                    return AdminUserDetailsPage(
                      key: ValueKey<String>(uid),
                      uid: uid,
                      repository: users,
                      eventsRepository: events,
                      initialDetails: extra is AdminUserDetailsResult
                          ? extra
                          : null,
                    );
                  },
                ),
              ],
            ),
          ),
          _section(
            GoRoute(
              path: '/reports',
              builder: (context, state) =>
                  AdminReportsPage(repository: reportsRepository),
            ),
          ),
        ],
      ),
    ],
  );
}

StatefulShellBranch _section(GoRoute route) =>
    StatefulShellBranch(routes: <RouteBase>[route]);
