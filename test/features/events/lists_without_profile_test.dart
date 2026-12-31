import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mvp_compy/features/auth/domain/entities/auth_user.dart';
import 'package:mvp_compy/features/auth/presentation/providers/auth_providers.dart';
import 'package:mvp_compy/features/events/domain/entities/events_filter.dart';
import 'package:mvp_compy/features/events/domain/repositories/events_repository.dart';
import 'package:mvp_compy/features/events/presentation/providers/events_providers.dart';
import 'package:mvp_compy/features/notifications/domain/entities/app_notification.dart';
import 'package:mvp_compy/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:mvp_compy/features/notifications/presentation/providers/notifications_providers.dart';
import 'package:mvp_compy/features/profile/domain/entities/user_profile.dart';
import 'package:mvp_compy/features/profile/presentation/providers/profile_providers.dart';
import 'package:mvp_compy/shared/models/event.dart';
import 'package:mvp_compy/shared/models/paged_result.dart';
import 'package:mvp_compy/shared/models/user_summary.dart';

const _login = AuthUser(
  uid: 'ana',
  email: '',
  displayName: 'Ana',
  hasUsername: true,
  hasFavoriteSports: true,
);

/// Registra cada consulta com o uid de quem ela era.
class _Eventos extends Fake implements EventsRepository {
  final List<String> reads = <String>[];

  @override
  Future<PagedResult<Event>> fetchPage({
    Object? cursor,
    int pageSize = 10,
    EventsFilter filter = const EventsFilter(),
  }) async {
    reads.add('outros');
    return const PagedResult<Event>(
      items: <Event>[],
      cursor: null,
      hasMore: false,
    );
  }

  @override
  Future<List<Event>> fetchCreatedBy(
    String uid, {
    EventsFilter filter = const EventsFilter(),
  }) async {
    reads.add('criados por $uid');
    return const <Event>[];
  }

  @override
  Stream<List<Event>> watchJoinedActive(String uid) {
    reads.add('participando $uid');
    return Stream<List<Event>>.value(const <Event>[]);
  }
}

class _Notificacoes extends Fake implements NotificationsRepository {
  _Notificacoes(this.reads);
  final List<String> reads;

  @override
  Stream<List<AppNotification>> watch(String uid) {
    reads.add('notificações $uid');
    return Stream<List<AppNotification>>.value(const <AppNotification>[]);
  }
}

({ProviderContainer container, List<String> reads}) _montar({
  required Future<UserProfile> Function() perfil,
  Stream<AuthUser?>? auth,
}) {
  final eventos = _Eventos();
  final container = ProviderContainer(
    overrides: <Override>[
      authStateProvider
          .overrideWith((ref) => auth ?? Stream<AuthUser?>.value(_login)),
      currentProfileProvider.overrideWith((ref) => perfil()),
      eventsRepositoryProvider.overrideWithValue(eventos),
      notificationsRepositoryProvider
          .overrideWithValue(_Notificacoes(eventos.reads)),
    ],
  );
  addTearDown(container.dispose);
  for (final provider in <ProviderListenable<Object?>>[
    paginatedEventsProvider,
    myEventsProvider,
    joinedActiveEventsProvider,
    notificationsProvider,
  ]) {
    container.listen(provider, (_, __) {});
  }
  return (container: container, reads: eventos.reads);
}

void main() {
  test('listas e notificações não esperam a leitura do perfil', () async {
    final app = _montar(perfil: () => Completer<UserProfile>().future);
    await pumpEventQueue();

    expect(app.container.read(paginatedEventsProvider).hasValue, isTrue);
    expect(app.container.read(myEventsProvider).hasValue, isTrue);
    expect(app.container.read(joinedActiveEventsProvider).hasValue, isTrue);
    expect(app.container.read(notificationsProvider).hasValue, isTrue);
    expect(
      app.reads,
      containsAll(<String>[
        'criados por ana',
        'participando ana',
        'notificações ana',
      ]),
    );
  });

  test('editar o perfil não relê as listas', () async {
    final app = _montar(
      perfil: () async => const UserProfile(
        summary: UserSummary(
          id: 'ana',
          name: 'Ana',
          handle: '@ana',
          avatarUrl: '',
        ),
        bio: '',
        favoriteSports: [],
        badges: [],
        friends: [],
        gallery: [],
      ),
    );
    app.container.listen(currentUserSummaryProvider, (_, __) {});
    await pumpEventQueue();
    app.reads.clear();

    // É o que Editar perfil, a foto e os esportes favoritos fazem ao gravar.
    app.container.invalidate(currentProfileProvider);
    await pumpEventQueue();

    expect(app.reads, isEmpty);
  });

  test('sem ninguém logado não consulta nada', () async {
    final app = _montar(
      perfil: () => Completer<UserProfile>().future,
      auth: Stream<AuthUser?>.value(null),
    );
    await pumpEventQueue();

    expect(app.reads, isEmpty);
    expect(app.container.read(myEventsProvider).valueOrNull, isEmpty);
  });
}
