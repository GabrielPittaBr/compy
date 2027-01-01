import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/user_profile.dart';
import 'providers/profile_providers.dart';

/// Entrega o perfil da sessão uma única vez: na hora, se já está em cache, ou
/// quando chegar. Chame no `initState` de um formulário.
///
/// Uma vez só, porque o perfil é reemitido a cada mudança no servidor, e isso
/// apagaria o que a pessoa já digitou.
void onFirstProfile(WidgetRef ref, void Function(UserProfile profile) fill) {
  var filled = false;
  ref.listenManual<AsyncValue<UserProfile>>(
    currentProfileProvider,
    (_, next) {
      final profile = next.valueOrNull;
      if (filled || profile == null) return;
      filled = true;
      fill(profile);
    },
    fireImmediately: true,
  );
}
