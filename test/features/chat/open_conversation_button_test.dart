import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mvp_compy/features/chat/domain/repositories/chat_repository.dart';
import 'package:mvp_compy/features/chat/presentation/open_conversation.dart';
import 'package:mvp_compy/features/chat/presentation/providers/chat_providers.dart';
import 'package:mvp_compy/features/profile/presentation/providers/profile_providers.dart';
import 'package:mvp_compy/shared/models/user_summary.dart';

const _eu = UserSummary(id: 'eu', name: 'Ana', handle: '@ana', avatarUrl: '');
const _peer =
    UserSummary(id: 'peer', name: 'Bia', handle: '@bia', avatarUrl: '');

/// Só termina de abrir quando o teste manda.
class _Chat implements ChatRepository {
  final aberta = Completer<String>();
  int pedidos = 0;

  @override
  Future<String> openConversationWith({
    required UserSummary me,
    required UserSummary peer,
  }) {
    pedidos++;
    return aberta.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Pagina extends ConsumerStatefulWidget {
  const _Pagina(this.peer);
  final UserSummary peer;

  @override
  ConsumerState<_Pagina> createState() => _PaginaState();
}

class _PaginaState extends ConsumerState<_Pagina> with OpensConversation {
  @override
  Widget build(BuildContext context) => Scaffold(
        body: TextButton(
          onPressed: () => openConversation(widget.peer),
          child: Text(openingConversation ? 'abrindo' : 'mensagem'),
        ),
      );
}

Future<GoRouter> _abrir(
  WidgetTester tester,
  _Chat chat, {
  UserSummary peer = _peer,
}) async {
  final router = GoRouter(routes: <RouteBase>[
    GoRoute(path: '/', builder: (_, __) => _Pagina(peer)),
    GoRoute(
      path: '/chat/:id',
      builder: (_, state) => Text('sala ${state.pathParameters['id']}'),
    ),
  ]);
  addTearDown(router.dispose);
  await tester.pumpWidget(ProviderScope(
    overrides: <Override>[
      currentUserSummaryProvider.overrideWith((ref) async => _eu),
      chatRepositoryProvider.overrideWithValue(chat),
    ],
    child: MaterialApp.router(routerConfig: router),
  ));
  return router;
}

void main() {
  testWidgets('dois toques abrem uma conversa só, e o voltar solta o botão',
      (tester) async {
    final chat = _Chat();
    final router = await _abrir(tester, chat);
    await tester.tap(find.byType(TextButton));
    await tester.pump();
    expect(find.text('abrindo'), findsOneWidget);
    await tester.tap(find.byType(TextButton));
    await tester.pump();
    expect(chat.pedidos, 1);

    chat.aberta.complete('eu_peer');
    await tester.pumpAndSettle();
    expect(find.text('sala eu_peer'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('mensagem'), findsOneWidget);
  });

  testWidgets('ninguém abre conversa consigo mesmo', (tester) async {
    final chat = _Chat();
    await _abrir(tester, chat, peer: _eu);
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();

    expect(chat.pedidos, 0);
    expect(find.text('mensagem'), findsOneWidget);
  });
}
