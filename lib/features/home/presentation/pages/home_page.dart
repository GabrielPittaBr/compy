import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../features/events/domain/entities/events_filter.dart';
import '../../../../features/events/presentation/providers/events_providers.dart';
import '../../../../features/events/presentation/widgets/events_filter_sheet.dart';
import '../../../../features/profile/presentation/providers/profile_providers.dart';
import '../../../../shared/widgets/event_card.dart';
import '../../../../shared/widgets/event_status_chip.dart';
import '../../../../shared/widgets/location_disclosure.dart';
import '../../../notifications/presentation/providers/notifications_providers.dart';
import '../providers/home_providers.dart';
import '../widgets/category_circle.dart';
import '../widgets/explore_map_card.dart';
import '../widgets/greeting_header.dart';
import '../widgets/search_field.dart';

/// Tela inicial (RF07 + RF11): saudação, busca, categorias, mapa preview e
/// listagem de eventos próximos.
///
/// Cada bloco escuta só o que mostra: uma notificação nova refaz o cabeçalho,
/// e não o mapa e a lista junto. Os cards são montados conforme a rolagem.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        // Os eventos são lidos uma vez, sem listener: puxar para baixo é o
        // jeito de ver vagas e eventos novos sem sair da Home.
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(openEventsProvider.future),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const _Greeting(),
                      const SizedBox(height: 16),
                      const SearchField(),
                      const SizedBox(height: 24),
                      const _SectionTitle(AppStrings.homeCategories),
                      const SizedBox(height: 12),
                      const _Categories(),
                      const SizedBox(height: 24),
                      const _SectionTitle(AppStrings.homeExplore),
                      const SizedBox(height: 12),
                      ExploreMapCard(onTap: () => context.go(AppRoutes.maps)),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          children: <Widget>[
                            const _SectionTitle(AppStrings.homeNearbyEvents),
                            TextButton.icon(
                              onPressed: () {},
                              icon: const Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                                color: AppColors.onSurfaceMuted,
                              ),
                              label: const Text(
                                AppStrings.homeFilterByDate,
                                style: TextStyle(
                                  color: AppColors.onSurfaceMuted,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Sem localização, a lista parte do centro de Taquara; o
                      // cartão oferece ligar, com o aviso antes do pedido.
                      const LocationPromptCard(),
                    ],
                  ),
                ),
              ),
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: _NearbyEvents(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Saudação, avatar e sino.
class _Greeting extends ConsumerWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GreetingHeader(
      userName: ref.watch(greetingNameProvider),
      avatarUrl: ref.watch(
        currentUserSummaryProvider.select((user) => user.valueOrNull?.avatarUrl),
      ),
      // `go`, e não `push`: o avatar troca de aba. Mesmo caminho do carrossel
      // de categorias logo abaixo, que leva a Eventos.
      onAvatarTap: () => context.go(AppRoutes.profile),
      onSettingsTap: () => context.push(AppRoutes.settings),
      unreadNotifications: ref.watch(unreadNotificationsCountProvider),
      onNotificationsTap: () => context.push(AppRoutes.notifications),
    );
  }
}

/// Carrossel de modalidades.
class _Categories extends ConsumerWidget {
  const _Categories();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        // +1 para o "Ver mais" no fim da fileira.
        itemCount: categories.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, i) {
          if (i == categories.length) {
            return MoreCategoriesCircle(
              onTap: () => showEventsFilterSheet(
                context,
                navigateToEventsOnApply: true,
              ),
            );
          }
          return CategoryCircle(
            category: categories[i],
            // Seta o filtro antes de trocar de aba: o PaginatedEventsController
            // observa esse provider e já reconstrói a lista filtrada.
            onTap: () {
              ref.read(eventsFilterProvider.notifier).state =
                  const EventsFilter().withSport(categories[i].sport);
              context.go(AppRoutes.events);
            },
          );
        },
      ),
    );
  }
}

/// Lista de eventos próximos, em sliver.
class _NearbyEvents extends ConsumerWidget {
  const _NearbyEvents();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(nearbyEventsProvider).when(
          data: (events) => events.isEmpty
              ? const SliverToBoxAdapter(
                  child: _NearbyMessage(AppStrings.homeNearbyEmpty),
                )
              : SliverList.builder(
                  itemCount: events.length,
                  itemBuilder: (context, i) {
                    final event = events[i];
                    return EventStatusBuilder(
                      key: ValueKey<String>(event.id),
                      event: event,
                      builder: (context, status) => EventCard(
                        event: event,
                        status: status,
                        actionLabel: AppStrings.eventJoin,
                        onOpen: () =>
                            context.go(AppRoutes.eventDetailPath(event.id)),
                      ),
                    );
                  },
                ),
          loading: () => const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
          error: (_, __) => const SliverToBoxAdapter(
            child: _NearbyMessage(AppStrings.homeNearbyError),
          ),
        );
  }
}

/// Recado no lugar da lista — vazio ou falha. Ocupa o mesmo espaço de um
/// card para a seção não colapsar contra o rodapé.
class _NearbyMessage extends StatelessWidget {
  const _NearbyMessage(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.onSurfaceMuted,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.onSurface,
      ),
    );
  }
}
