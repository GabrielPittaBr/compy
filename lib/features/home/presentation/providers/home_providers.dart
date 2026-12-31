import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_flags.dart';
import '../../../../core/constants/app_geo.dart';
import '../../../../core/providers/clock_providers.dart';
import '../../../../core/providers/location_providers.dart';
import '../../../../shared/models/event.dart';
import '../../../../shared/models/sport.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../data/datasources/home_remote_datasource.dart';
import '../../data/repositories/home_repository_impl.dart';
import '../../domain/entities/sport_category.dart';
import '../../domain/repositories/home_repository.dart';
import '../../domain/usecases/get_categories.dart';
import '../../domain/usecases/get_nearby_events.dart';

/// Providers da feature Home. Toda a árvore de DI parte daqui — substituir
/// o `homeRepositoryProvider` em testes mocka todo o fluxo.
final homeRemoteDataSourceProvider = Provider<HomeRemoteDataSource?>(
  (ref) => kUseFirebaseRepos
      ? HomeRemoteDataSource(FirebaseFirestore.instance)
      : null,
);

final homeRepositoryProvider = Provider<HomeRepository>(
  (ref) => HomeRepositoryImpl(
    ref.watch(homeRemoteDataSourceProvider),
    clock: ref.watch(clockProvider),
  ),
);

final getCategoriesProvider = Provider<GetCategories>(
  (ref) => GetCategories(ref.watch(homeRepositoryProvider)),
);

final getNearbyEventsProvider =
    Provider<GetNearbyEvents>((_) => const GetNearbyEvents());

/// Categorias do carrossel, seguindo os esportes favoritos do perfil.
///
/// Lê o perfil **sem esperar**: enquanto ele não chega, o carrossel mostra o
/// trio padrão e troca sozinho quando os favoritos aparecem. Segurar a Home
/// em branco por causa de uma faixa de categorias seria trocar um problema
/// pequeno por um grande — e quem pulou o onboarding nunca teria favoritos
/// para esperar.
final categoriesProvider = Provider<List<SportCategory>>((ref) {
  final List<Sport> favoriteSports =
      ref.watch(currentProfileProvider).valueOrNull?.favoriteSports ??
          const <Sport>[];
  return ref.watch(getCategoriesProvider).call(favoriteSports: favoriteSports);
});

/// Eventos ainda não encerrados, lidos uma vez do Firestore. É o que se
/// invalida para recarregar a Home (ao puxar, e no `invalidateEventLists`).
///
/// O uid só está aqui para refazer a consulta quando o usuário troca: no
/// logout as regras do Firestore recusam a leitura com `permission-denied`,
/// e sem isto quem entrava de novo via a Home presa no erro até reabrir o app.
final openEventsProvider = FutureProvider<List<Event>>((ref) {
  ref.watch(authStateProvider.select((auth) => auth.valueOrNull?.uid));
  return ref.watch(homeRepositoryProvider).fetchOpenEvents();
});

/// Eventos próximos à posição do usuário (RF03).
///
/// Não espera a localização: enquanto ela não chega, a conta parte do centro
/// de Taquara, e cada posição melhor refaz a ordem sobre o lote já lido. A
/// Home ficava em branco até 10 s dentro de casa, com o GPS mudo.
final nearbyEventsProvider = Provider<AsyncValue<List<Event>>>((ref) {
  final center =
      ref.watch(userPositionProvider).valueOrNull ?? AppGeo.taquaraCenter;
  final getNearbyEvents = ref.watch(getNearbyEventsProvider);
  return ref
      .watch(openEventsProvider)
      .whenData((events) => getNearbyEvents(events, center));
});

/// Nome de exibição do usuário logado, vindo do AuthUser autenticado.
final greetingNameProvider = Provider<String>((ref) {
  final profileName =
      ref.watch(currentProfileProvider).valueOrNull?.summary.name;
  if (profileName != null && profileName.isNotEmpty) return profileName;
  final authUser = ref.watch(authStateProvider).valueOrNull;
  return authUser?.displayName ?? '';
});
