import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/username_rules.dart';
import '../../../../shared/widgets/centered_message.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../profile/domain/usecases/search_users.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../open_conversation.dart';

/// Busca por handle para iniciar uma conversa.
///
/// Escolher alguém abre a conversa existente ou cria uma nova — o id é
/// determinístico, então os dois caminhos terminam no mesmo documento.
///
/// A tela "Adicionar amigo" é esta mesma busca com outro [title]: tocar na
/// linha abre o perfil, onde fica o botão de amizade.
class NewConversationPage extends ConsumerStatefulWidget {
  const NewConversationPage(
      {this.title = AppStrings.chatNewConversation, super.key});

  final String title;

  @override
  ConsumerState<NewConversationPage> createState() =>
      _NewConversationPageState();
}

class _NewConversationPageState extends ConsumerState<NewConversationPage>
    with OpensConversation {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(userSearchProvider(_query));

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _controller,
              autofocus: true,
              // Mesmas regras do cadastro: handle é minúsculo e sem acento,
              // então digitar "João" não pode virar uma busca que nunca acha.
              inputFormatters: UsernameRules.inputFormatters,
              textInputAction: TextInputAction.search,
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: AppStrings.chatSearchHandleHint,
                prefixIcon: Icon(Icons.alternate_email),
              ),
            ),
          ),
          if (openingConversation) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: results.when(
              data: (users) {
                if (_query.trim().replaceFirst('@', '').length <
                    SearchUsers.minPrefixLength) {
                  return const CenteredMessage(AppStrings.chatSearchPrompt);
                }
                if (users.isEmpty) {
                  return const CenteredMessage(AppStrings.chatSearchEmpty);
                }
                return ListView.separated(
                  itemCount: users.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, indent: 76),
                  itemBuilder: (context, i) {
                    final user = users[i];
                    return ListTile(
                      onTap: openingConversation
                          ? null
                          : () =>
                              context.push(AppRoutes.publicProfileFor(user.id)),
                      leading: UserAvatar(user: user, radius: 24),
                      title: Text(
                        user.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        user.handle,
                        style: const TextStyle(color: AppColors.onSurfaceMuted),
                      ),
                      trailing: IconButton(
                        tooltip: AppStrings.profileMessage,
                        icon: const Icon(Icons.chat_bubble_outline),
                        onPressed: openingConversation
                            ? null
                            : () => openConversation(user, inChatTab: true),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) =>
                  const CenteredMessage(AppStrings.chatSearchError),
            ),
          ),
        ],
      ),
    );
  }
}
