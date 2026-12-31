import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/centered_message.dart';
import '../../../../shared/widgets/section_title.dart';
import '../../../../shared/widgets/sport_chips.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../chat/presentation/open_conversation.dart';
import '../../../friends/presentation/widgets/friendship_actions.dart';
import '../../../safety/presentation/widgets/safety_menu.dart';
import '../providers/profile_providers.dart';
import 'profile_page.dart';

class PublicProfilePage extends ConsumerStatefulWidget {
  const PublicProfilePage({required this.uid, super.key});

  final String uid;

  @override
  ConsumerState<PublicProfilePage> createState() => _PublicProfilePageState();
}

class _PublicProfilePageState extends ConsumerState<PublicProfilePage>
    with OpensConversation {
  @override
  Widget build(BuildContext context) {
    // A rota pública para o próprio uid reutiliza a tela proprietária, sem
    // oferecer conversa consigo mesmo nem trocar a pilha de navegação.
    if (widget.uid == ref.watch(currentUserIdProvider)) {
      return const ProfilePage();
    }

    final profile = ref.watch(publicProfileProvider(widget.uid));
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.profilePublicTitle),
        actions: <Widget>[
          // Denunciar e bloquear (chore/lgpd): também para perfis que já
          // não carregam, porque quem incomoda pode ter apagado a bio.
          UserSafetyMenu(
            uid: widget.uid,
            name: profile.valueOrNull?.summary.name ?? '',
          ),
        ],
      ),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => CenteredMessage(
          AppStrings.profilePublicError,
          onRetry: () => ref.invalidate(publicProfileProvider(widget.uid)),
        ),
        data: (value) {
          if (value == null) {
            return const CenteredMessage(AppStrings.profilePublicNotFound);
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            children: <Widget>[
              Center(child: UserAvatar(user: value.summary, radius: 56)),
              const SizedBox(height: 12),
              Text(
                value.summary.name,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                value.summary.handle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.onSurfaceMuted),
              ),
              const SizedBox(height: 20),
              FriendshipActions(
                peerId: value.summary.id,
                onMessage: () => openConversation(value.summary),
                messageLoading: openingConversation,
              ),
              if (value.bio.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 24),
                Text(value.bio.trim()),
              ],
              const SizedBox(height: 28),
              const SectionTitle(AppStrings.profileFavoriteSports),
              const SizedBox(height: 12),
              if (value.favoriteSports.isEmpty)
                const Text(
                  AppStrings.profileNoFavoriteSports,
                  style: TextStyle(color: AppColors.onSurfaceMuted),
                )
              else
                SportChips(value.favoriteSports),
            ],
          );
        },
      ),
    );
  }
}
