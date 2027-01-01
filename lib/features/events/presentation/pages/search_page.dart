import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/centered_message.dart';
import '../../../../shared/widgets/event_card.dart';
import '../../../../shared/widgets/event_status_chip.dart';
import '../providers/search_providers.dart';

/// Tela de busca de eventos por nome ou modalidade esportiva.
///
/// Aberta pelo [SearchField] da Home. O campo alimenta o
/// `searchQueryProvider`; os resultados chegam com debounce de 500ms via
/// `searchResultsProvider`.
class SearchPage extends ConsumerWidget {
  const SearchPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(searchQueryProvider);
    final resultsAsync = ref.watch(searchResultsProvider);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: AppStrings.searchHint,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
          onChanged: (value) =>
              ref.read(searchQueryProvider.notifier).state = value,
        ),
        actions: const <Widget>[
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(Icons.search, color: AppColors.onSurfaceMuted),
          ),
        ],
      ),
      body: query.trim().length < 2
          ? const CenteredMessage(AppStrings.searchPrompt)
          : resultsAsync.when(
              data: (events) {
                if (events.isEmpty) {
                  return const CenteredMessage(AppStrings.searchNoResults);
                }
                return ListView.separated(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  itemCount: events.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final e = events[i];
                    return EventStatusBuilder(
                      event: e,
                      builder: (context, status) => EventCard(
                        event: e,
                        status: status,
                        actionLabel: AppStrings.eventSeeMore,
                        onOpen: () =>
                            context.go(AppRoutes.eventDetailPath(e.id)),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => CenteredMessage('Erro na busca: $e'),
            ),
    );
  }
}
