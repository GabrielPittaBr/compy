import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/routes/app_router.dart';
import '../../../shared/models/user_summary.dart';
import '../../../shared/widgets/app_messages.dart';
import '../../profile/presentation/providers/profile_providers.dart';
import '../domain/entities/conversation_not_allowed_exception.dart';
import 'providers/chat_providers.dart';

/// Abre a conversa com alguém, para toda tela que tem um botão de mensagem.
///
/// A trava contra toque duplo mora aqui: o id determinístico evita a conversa
/// duplicada, mas não a navegação em dobro. Ela sempre se solta no fim, porque
/// a tela continua viva na aba dela e a pessoa pode voltar. Use
/// [openingConversation] para desenhar o botão desabilitado.
mixin OpensConversation<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool _opening = false;

  /// `true` enquanto a conversa está sendo aberta ou criada.
  bool get openingConversation => _opening;

  /// Abre (ou cria) a conversa com [peer]. Falha vira aviso, nunca exceção.
  ///
  /// A sala entra por cima desta tela, e o voltar retorna a ela. Com
  /// [inChatTab], vai para a aba Chat, e o voltar cai na lista de conversas.
  Future<void> openConversation(
    UserSummary peer, {
    bool inChatTab = false,
  }) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final me = await ref.read(currentUserSummaryProvider.future);
      if (me.id == peer.id) return;
      final conversationId =
          await ref.read(openConversationProvider).call(me: me, peer: peer);
      // A conversa nova ainda não está na lista nem no cache da sala.
      ref.invalidate(paginatedConversationsProvider);
      ref.invalidate(conversationProvider(conversationId));
      if (!mounted) return;
      final room = '${AppRoutes.chat}/$conversationId';
      if (inChatTab) {
        context.go(room);
      } else {
        // Sem await: o push só completa quando a sala fecha, e a trava
        // ficaria presa até lá.
        context.push<void>(room);
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showNotice(
        error is ConversationNotAllowedException
            ? AppStrings.chatNotAllowed
            : AppStrings.chatOpenConversationError,
      );
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }
}
