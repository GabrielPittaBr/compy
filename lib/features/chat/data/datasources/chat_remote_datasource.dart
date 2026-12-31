import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../shared/models/sport_place.dart';
import '../../domain/entities/message.dart';
import '../../domain/entities/place_cannot_be_shared_exception.dart';

/// Datasource Firestore real do chat. Quando a flag `kUseFirebaseRepos`
/// estiver ligada, este componente entrega streams reais via
/// `snapshots()`, atendendo o RNF02 (sincronização instantânea).
class ChatRemoteDataSource {
  ChatRemoteDataSource(this._firestore);
  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _conversation(String id) =>
      _firestore.collection('conversations').doc(id);

  /// Conversas de [userId], mais recentes primeiro.
  ///
  /// Requer índice composto `members` (array-contains) +
  /// `lastMessageAt` (desc) — ver `firestore.indexes.json`.
  Query<Map<String, dynamic>> _conversationsOf(String userId, int limit) =>
      _firestore
          .collection('conversations')
          .where('members', arrayContains: userId)
          .orderBy('lastMessageAt', descending: true)
          .limit(limit);

  /// Mensagens da conversa, da mais recente para a mais antiga. O `orderBy`
  /// desc numa subcoleção usa o índice automático.
  Query<Map<String, dynamic>> _messagesOf(String conversationId, int limit) =>
      _conversation(conversationId)
          .collection('messages')
          .orderBy('sentAt', descending: true)
          .limit(limit);

  /// Página de conversas do usuário, mais recentes primeiro. Passe o
  /// último documento da página anterior em [startAfter] para buscar a
  /// próxima (paginação com `startAfterDocument`).
  Future<QuerySnapshot<Map<String, dynamic>>> fetchConversationsPage(
    String userId, {
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = 10,
  }) {
    final query = _conversationsOf(userId, limit);
    return (startAfter == null ? query : query.startAfterDocument(startAfter))
        .get();
  }

  /// Primeira página de conversas, ao vivo.
  ///
  /// A paginação é feita com `get`, mas a página do topo precisa ser um
  /// listener: é dela que saem o preview da última mensagem e o contador de
  /// não-lidas, que mudam sozinhos quando chega mensagem. Sem isso o badge
  /// só apareceria depois de o usuário puxar a lista para atualizar.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchConversationsFirstPage(
    String userId, {
    int limit = 10,
  }) =>
      _conversationsOf(userId, limit).snapshots();

  /// Uma conversa avulsa, pelo id.
  ///
  /// A sala usa isto quando a conversa não está na página já carregada da
  /// lista — abrir por link direto, logo depois de criar, ou vindo de fora
  /// do chat. As regras recusam a leitura de conversa alheia, então a falha
  /// esperada aqui é `permission-denied`, não "documento inexistente".
  Future<DocumentSnapshot<Map<String, dynamic>>> fetchConversation(
    String conversationId,
  ) =>
      _conversation(conversationId).get();

  /// Se a conversa está na cópia que o Firestore guarda no aparelho. Não vai
  /// à rede: `false` quer dizer "não sei", e não "não existe".
  Future<bool> isConversationStored(String conversationId) async {
    try {
      final doc = await _conversation(conversationId)
          .get(const GetOptions(source: Source.cache));
      return doc.exists;
    } on FirebaseException {
      return false;
    }
  }

  /// As [limit] mensagens mais recentes, ao vivo (RNF02), da mais recente
  /// para a mais antiga.
  ///
  /// Antes a sala ouvia o histórico inteiro: cada abertura lia todas as
  /// mensagens da conversa. As anteriores vêm de [fetchMessagesBefore], uma
  /// vez só.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchRecentMessages(
    String conversationId, {
    int limit = 20,
  }) =>
      _messagesOf(conversationId, limit).snapshots();

  /// Página de mensagens anteriores a [startAfter], da mais recente para a
  /// mais antiga.
  Future<QuerySnapshot<Map<String, dynamic>>> fetchMessagesBefore(
    String conversationId, {
    required DocumentSnapshot<Map<String, dynamic>> startAfter,
    int limit = 20,
  }) =>
      _messagesOf(conversationId, limit).startAfterDocument(startAfter).get();

  /// Cria `conversations/{conversationId}`. Devolve `false` se as regras
  /// recusarem: a conversa pode já existir ou não ser permitida, e quem chama
  /// é que confere.
  ///
  /// **Só chamar depois de confirmar que a conversa não existe** — quem faz
  /// isso é o repositório. Este `set` não é inofensivo sobre documento
  /// existente: quando membros e resumos chegam iguais, as regras deixam
  /// passar como update e o payload aqui zera `lastMessage` e `unreadCounts`.
  ///
  /// `memberSummaries` precisa nascer aqui: a regra de update proíbe alterá-lo
  /// depois, então não há segunda chance de preencher nome e avatar.
  Future<bool> createConversation({
    required String conversationId,
    required Map<String, dynamic> memberSummaries,
  }) async {
    final members = memberSummaries.keys.toList();
    try {
      await _conversation(conversationId).set(
        <String, Object?>{
          'members': members,
          'memberSummaries': memberSummaries,
          'lastMessage': '',
          'lastMessageAt': FieldValue.serverTimestamp(),
          'unreadCounts': <String, Object?>{for (final uid in members) uid: 0},
        },
      );
      return true;
    } on FirebaseException catch (e) {
      // Os dois lados criando ao mesmo tempo: o perdedor da corrida tenta
      // gravar membros diferentes dos que já estão lá e é recusado.
      if (e.code == 'permission-denied' || e.code == 'already-exists') {
        return false;
      }
      rethrow;
    }
  }

  /// Os campos que toda mensagem tem.
  static Map<String, Object?> _message(String senderId, String text) =>
      <String, Object?>{
        'senderId': senderId,
        'text': text,
        'sentAt': FieldValue.serverTimestamp(),
      };

  /// O rodapé da conversa depois de uma mensagem para [peerId].
  static Map<String, Object?> _footer(String peerId, String text) =>
      <String, Object?>{
        'lastMessage': text,
        'lastMessageAt': FieldValue.serverTimestamp(),
        // Notação de ponto: mexe só na chave do peer e preserva a do
        // remetente. As regras enxergam `unreadCounts` como campo alterado,
        // que está na lista permitida do update.
        'unreadCounts.$peerId': FieldValue.increment(1),
      };

  /// Grava a mensagem e o rodapé da conversa no mesmo lote.
  ///
  /// [peerId] recebe +1 em `unreadCounts`. Vai junto no lote de propósito:
  /// sem Cloud Function é o remetente quem incrementa, e separar as duas
  /// escritas deixaria o contador desalinhado da mensagem se a segunda
  /// falhasse.
  Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    required String peerId,
    required String text,
    String? placeId,
  }) {
    if (placeId != null) {
      return _sendPlaceMessage(
        conversationId: conversationId,
        senderId: senderId,
        peerId: peerId,
        text: text,
        placeId: placeId,
      );
    }

    final batch = _firestore.batch();
    final convRef = _conversation(conversationId);
    batch.set(convRef.collection('messages').doc(), _message(senderId, text));
    batch.update(convRef, _footer(peerId, text));
    return batch.commit();
  }

  /// Compartilhamento usa transação, não batch enfileirável: transações
  /// precisam de servidor e falham offline sem deixar uma Mensagem de Local
  /// pendente para sincronizar depois. A leitura do local dentro da transação
  /// também fecha a corrida entre seleção e envio; Rules repetem a validação
  /// no commit como autoridade final.
  Future<void> _sendPlaceMessage({
    required String conversationId,
    required String senderId,
    required String peerId,
    required String text,
    required String placeId,
  }) {
    final convRef = _conversation(conversationId);
    final placeRef = _firestore.collection('places').doc(placeId);
    final messageRef = convRef.collection('messages').doc();

    return _firestore.runTransaction<void>((transaction) async {
      final placeSnapshot = await transaction.get(placeRef);
      final placeData = placeSnapshot.data();
      final place = placeSnapshot.exists && placeData != null
          ? SportPlace.tryFromFirestore(placeSnapshot.id, placeData)
          : null;
      if (place == null || place.status != PlaceStatus.active) {
        throw const PlaceCannotBeSharedException();
      }

      final snapshot = PlaceMessageSnapshot(
        name: place.name,
        imageUrl: place.imageUrl,
        primarySport: place.primarySport,
      );
      transaction.set(messageRef, <String, Object?>{
        ..._message(senderId, text),
        'placeId': place.id,
        'placeSnapshot': snapshot.toMap(),
      });
      transaction.update(convRef, _footer(peerId, text));
    });
  }

  /// Zera o contador de não-lidas de [userId] na conversa.
  Future<void> markAsRead({
    required String conversationId,
    required String userId,
  }) =>
      _conversation(conversationId)
          .update(<String, Object?>{'unreadCounts.$userId': 0});
}
