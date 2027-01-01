import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mvp_compy/features/chat/data/datasources/chat_remote_datasource.dart';
import 'package:mvp_compy/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:mvp_compy/features/chat/domain/entities/conversation.dart';
import 'package:mvp_compy/features/chat/domain/entities/conversation_not_allowed_exception.dart';
import 'package:mvp_compy/shared/models/user_summary.dart';

const _ana = UserSummary(id: 'ana', name: 'Ana', handle: '@ana', avatarUrl: '');
const _bia = UserSummary(id: 'bia', name: 'Bia', handle: '@bia', avatarUrl: '');

// ignore: subtype_of_sealed_class, must_be_immutable
class _Documento extends Fake
    implements DocumentSnapshot<Map<String, dynamic>> {
  _Documento({required this.exists});
  @override
  final bool exists;
  @override
  String get id => Conversation.idBetween('ana', 'bia');
  @override
  Map<String, dynamic>? data() => exists
      ? <String, dynamic>{
          'members': <String>['ana', 'bia'],
          'memberSummaries': <String, dynamic>{
            'ana': _ana.toMap(),
            'bia': _bia.toMap(),
          },
          'lastMessage': '',
          'unreadCounts': <String, dynamic>{},
        }
      : null;
}

/// Anota cada ida ao servidor, na ordem.
class _Chat extends Fake implements ChatRemoteDataSource {
  _Chat({
    this.noAparelho = false,
    this.noServidor = false,
    this.criacaoAceita = true,
    this.criadaPeloOutro = false,
  });

  final bool noAparelho;
  bool noServidor;
  final bool criacaoAceita;
  final bool criadaPeloOutro;
  final List<String> idas = <String>[];

  @override
  Future<bool> isConversationStored(String conversationId) async => noAparelho;

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> fetchConversation(
    String conversationId,
  ) async {
    idas.add('ler');
    return _Documento(exists: noServidor);
  }

  @override
  Future<bool> createConversation({
    required String conversationId,
    required Map<String, dynamic> memberSummaries,
  }) async {
    idas.add('criar');
    noServidor = criacaoAceita || criadaPeloOutro;
    return criacaoAceita;
  }
}

Future<String> _abrir(_Chat chat) =>
    ChatRepositoryImpl(chat).openConversationWith(me: _ana, peer: _bia);

void main() {
  final id = Conversation.idBetween('ana', 'bia');

  test('conversa guardada no aparelho abre sem ir ao servidor', () async {
    final chat = _Chat(noAparelho: true, noServidor: true);
    expect(await _abrir(chat), id);
    expect(chat.idas, isEmpty);
  });

  test('conversa só no servidor não é recriada', () async {
    final chat = _Chat(noServidor: true);
    expect(await _abrir(chat), id);
    expect(chat.idas, <String>['ler']);
  });

  test('conversa nova não é relida depois de criada', () async {
    final chat = _Chat();
    expect(await _abrir(chat), id);
    expect(chat.idas, <String>['ler', 'criar']);
  });

  test('recusa por corrida: o outro lado criou, segue para a sala', () async {
    final chat = _Chat(criacaoAceita: false, criadaPeloOutro: true);
    expect(await _abrir(chat), id);
    expect(chat.idas, <String>['ler', 'criar', 'ler']);
  });

  test('recusa das regras: a conversa não é permitida', () async {
    await expectLater(
      _abrir(_Chat(criacaoAceita: false)),
      throwsA(isA<ConversationNotAllowedException>()),
    );
  });
}
