import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/user_summary.dart';
import 'providers/profile_providers.dart';

/// A pessoa como está hoje em `users/{uid}`, para desenhar quem foi gravado
/// num evento. O evento guarda só o [snapshot] do dia em que ela entrou.
///
/// Enquanto o perfil carrega, vale o [snapshot]. Se o perfil não existe mais
/// (conta excluída), fica o nome gravado, sem a foto antiga.
UserSummary watchShownUser(WidgetRef ref, UserSummary snapshot) {
  final current = ref.watch(publicUserSummaryProvider(snapshot.id));
  if (current.hasValue && current.valueOrNull == null) {
    return UserSummary(
      id: snapshot.id,
      name: snapshot.name,
      handle: snapshot.handle,
      avatarUrl: '',
    );
  }
  return current.valueOrNull ?? snapshot;
}
