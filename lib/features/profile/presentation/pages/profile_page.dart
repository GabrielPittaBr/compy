import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/centered_message.dart';
import '../../../../shared/widgets/section_title.dart';
import '../../../../shared/widgets/sport_chips.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../ratings/domain/entities/rating_summary.dart';
import '../../../ratings/presentation/providers/ratings_providers.dart';
import '../providers/profile_providers.dart';
import '../widgets/badges_row.dart';
import '../widgets/friends_avatars.dart';
import '../widgets/photo_gallery.dart';
import '../widgets/profile_header.dart';
import '../widgets/rating_breakdown.dart';

/// Tela "4 Perfil" — RF01 (cadastro), RF08 (gamificação) e RF10 (galeria).
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.profileTitle),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sair',
            onPressed: () async {
              await ref.read(authControllerProvider.notifier).signOut();
            },
          ),
        ],
      ),
      body: profileAsync.when(
        data: (profile) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ProfileHeader(
                summary: profile.summary,
                onEdit: () => context.push(AppRoutes.profileEdit),
              ),
              if (profile.bio.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                Text(profile.bio.trim()),
              ],
              const SizedBox(height: 24),
              Row(
                children: <Widget>[
                  const SectionTitle(AppStrings.profileFavoriteSports),
                  const Spacer(),
                  // Entrada dedicada em vez de sequestrar "Editar perfil":
                  // aquele botão abre a edição do nome, da bio e da foto.
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    color: AppColors.onSurfaceMuted,
                    tooltip: AppStrings.profileEditFavoriteSports,
                    visualDensity: VisualDensity.compact,
                    onPressed: () =>
                        context.push(AppRoutes.profileFavoriteSports),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SportChips(profile.favoriteSports),
              const SizedBox(height: 24),
              const SectionTitle(AppStrings.profileBadges),
              const SizedBox(height: 12),
              BadgesRow(
                badges: profile.badges,
                onSeeMore: () => context.push(AppRoutes.profileBadges),
              ),
              const SizedBox(height: 24),
              const FriendsSection(),
              const SizedBox(height: 24),
              const SectionTitle(AppStrings.profileRatings),
              const SizedBox(height: 12),
              RatingBreakdown(
                summary: ref
                        .watch(ratingSummaryProvider((
                          type: RatingTargetType.user,
                          id: profile.summary.id,
                        )))
                        .valueOrNull ??
                    RatingSummary.empty,
              ),
              const SizedBox(height: 24),
              const SectionTitle(AppStrings.profileGallery),
              const SizedBox(height: 12),
              PhotoGallery(photos: profile.gallery),
              const SizedBox(height: 32),
            ],
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => CenteredMessage(AppStrings.unexpectedError(e)),
      ),
    );
  }
}
