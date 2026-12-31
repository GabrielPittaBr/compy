import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mvp_compy/features/auth/domain/entities/auth_user.dart';
import 'package:mvp_compy/features/auth/presentation/providers/auth_providers.dart';
import 'package:mvp_compy/features/home/data/repositories/home_repository_impl.dart';
import 'package:mvp_compy/features/home/presentation/providers/home_providers.dart';
import 'package:mvp_compy/shared/models/event.dart';

/// Conta quantas vezes os eventos foram lidos.
class _CountingHomeRepository extends HomeRepositoryImpl {
  _CountingHomeRepository() : super(null);

  int reads = 0;

  @override
  Future<List<Event>> fetchOpenEvents() async {
    reads++;
    return const <Event>[];
  }
}

AuthUser _user(String uid) => AuthUser(
      uid: uid,
      email: '$uid@compy.test',
      displayName: uid,
      hasUsername: true,
      hasFavoriteSports: true,
    );

void main() {
  test('refaz a consulta de eventos próximos quando o usuário troca', () async {
    final auth = StreamController<AuthUser?>();
    addTearDown(auth.close);
    final repository = _CountingHomeRepository();
    final container = ProviderContainer(
      overrides: <Override>[
        authStateProvider.overrideWith((_) => auth.stream),
        homeRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    container.listen(openEventsProvider, (_, __) {});

    auth.add(_user('ana'));
    await container.read(openEventsProvider.future);
    final afterLogin = repository.reads;

    // Logout seguido de outro login, sem reiniciar o app.
    auth.add(null);
    await Future<void>.delayed(Duration.zero);
    auth.add(_user('bia'));
    await Future<void>.delayed(Duration.zero);
    await container.read(openEventsProvider.future);

    expect(repository.reads, greaterThan(afterLogin));
  });
}
