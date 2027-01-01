import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/action_button.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/load_more.dart';
import '../providers/chat_providers.dart';
import '../widgets/conversation_tile.dart';

/// Tela "5 Chat" — lista paginada de conversas (blocos de 10) com
/// scroll infinito.
class ConversationsPage extends ConsumerWidget {
  const ConversationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conversationsAsync = ref.watch(paginatedConversationsProvider);
    final isEmpty = conversationsAsync.hasValue &&
        conversationsAsync.valueOrNull!.isEmpty &&
        !ref.read(paginatedConversationsProvider.notifier).hasMore;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          AppStrings.chatTitle,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        backgroundColor: AppColors.surface,
      ),
      floatingActionButton: isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.go(AppRoutes.chatNew),
              tooltip: AppStrings.chatNewConversation,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.edit_square),
              label: const Text(AppStrings.chatNewConversation),
            ),
      body: conversationsAsync.when(
        data: (conversations) {
          final hasMore =
              ref.read(paginatedConversationsProvider.notifier).hasMore;

          if (conversations.isEmpty && !hasMore) {
            return RefreshIndicator(
              onRefresh: () =>
                  ref.refresh(paginatedConversationsProvider.future),
              child: const _EmptyConversations(),
            );
          }

          return RefreshIndicator(
            onRefresh: () => ref.refresh(paginatedConversationsProvider.future),
            child: LoadMoreOnScroll(
              // Depois de uma falha, quem pede de novo é o botão do rodapé.
              onLoadMore: () {
                final controller =
                    ref.read(paginatedConversationsProvider.notifier);
                if (!controller.loadMoreFailed) controller.loadMore();
              },
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(top: 8, bottom: 96),
                // +1 para o footer de "carregando mais".
                itemCount: conversations.length + (hasMore ? 1 : 0),
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, indent: 88, endIndent: 20),
                itemBuilder: (context, i) {
                  if (i == conversations.length) {
                    final controller =
                        ref.read(paginatedConversationsProvider.notifier);
                    return LoadMoreFooter(
                      error: controller.loadMoreFailed
                          ? AppStrings.chatLoadMoreError
                          : null,
                      onRetry: controller.loadMore,
                    );
                  }
                  final c = conversations[i];
                  return ConversationTile(
                    conversation: c,
                    onTap: () => context.go('${AppRoutes.chat}/${c.id}'),
                  );
                },
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => EmptyState(
          icon: Icons.wifi_off_rounded,
          title: AppStrings.chatLoadErrorTitle,
          hint: AppStrings.chatLoadErrorHint,
          action: ActionButton(
            label: AppStrings.commonRetry,
            icon: Icons.refresh_rounded,
            tone: ActionTone.outlined,
            onPressed: () => ref.invalidate(paginatedConversationsProvider),
          ),
        ),
      ),
    );
  }
}

class _EmptyConversations extends StatelessWidget {
  const _EmptyConversations();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 24, 28, 48),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const _EmptyIllustration(),
                    const SizedBox(height: 24),
                    const Text(
                      AppStrings.chatEmptyTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      AppStrings.chatEmptyHint,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.4,
                        color: AppColors.onSurfaceMuted,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => context.go(AppRoutes.chatNew),
                      icon: const Icon(Icons.chat_bubble_outline),
                      label: const Text(AppStrings.chatStartConversation),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        minimumSize: const Size(190, 48),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _EmptyIllustration extends StatelessWidget {
  const _EmptyIllustration();

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 132,
        height: 100,
        child: Stack(
          children: <Widget>[
            Positioned(
              left: 8,
              top: 2,
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.chat_bubble_rounded,
                  size: 38,
                  color: AppColors.primary,
                ),
              ),
            ),
            Positioned(
              right: 4,
              bottom: 0,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.13),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 3),
                ),
                child: const Icon(
                  Icons.sports_soccer,
                  size: 31,
                  color: AppColors.secondary,
                ),
              ),
            ),
          ],
        ),
      );
}
