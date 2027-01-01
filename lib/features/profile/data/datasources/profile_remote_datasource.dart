import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/services/avatar_storage.dart';
import '../../../../core/utils/firebase_errors.dart';
import '../../../../core/utils/firestore_queries.dart';
import '../../../../core/utils/text_normalizer.dart';
import '../../../../shared/models/sport.dart';

class ProfileRemoteDataSource {
  ProfileRemoteDataSource(this._firestore, this._avatars, {FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _firestore;
  final AvatarStorage _avatars;
  final FirebaseAuth _auth;

  void _requireOwner(String uid) {
    if (uid.isEmpty || _auth.currentUser?.uid != uid) {
      final error =
          StateError('Usuário não autenticado para editar este perfil.');
      FirebaseErrors.logFailure(
          'ProfileDetails.identity', error, StackTrace.current);
      throw error;
    }
  }

  Future<void> updatePublicDetails(String uid, String name, String bio) async {
    _requireOwner(uid);
    try {
      await _merge(uid, <String, dynamic>{
        'name': name,
        'nameLower': TextNormalizer.normalize(name),
        'bio': bio,
      });
    } catch (error, stack) {
      FirebaseErrors.logFailure('ProfileDetails.firestore', error, stack);
      rethrow;
    }
  }

  Future<void> updateAuthDisplayName(String uid, String name) async {
    _requireOwner(uid);
    final user = _auth.currentUser!;
    if (user.displayName != name) {
      try {
        await user.updateDisplayName(name);
      } catch (error, stack) {
        FirebaseErrors.logFailure('ProfileDetails.auth', error, stack);
        rethrow;
      }
    }
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> fetchById(String userId) {
    return _firestore.collection('users').doc(userId).get();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchById(String userId) {
    return _firestore.collection('users').doc(userId).snapshots();
  }

  /// Grava só [fields] em `users/{uid}`.
  ///
  /// `set` com merge, não `update`: preserva os demais campos do perfil em
  /// vez de exigir que o chamador conheça todos eles.
  ///
  /// Não serve para criar o documento do zero — um `users/{uid}` só com estes
  /// campos é recusado por `validProfile()`, que exige `id == userId`. Nem
  /// precisa: quem ainda não tem perfil é mandado para `/username` antes de
  /// chegar às telas que gravam aqui.
  Future<void> _merge(String userId, Map<String, dynamic> fields) =>
      _firestore
          .collection('users')
          .doc(userId)
          .set(fields, SetOptions(merge: true));

  /// Grava o array de esportes favoritos em `users/{uid}`.
  Future<void> updateFavoriteSports(String userId, List<String> sports) =>
      _merge(userId, <String, dynamic>{Sport.favoriteSportsField: sports});

  /// Envia a foto ao Storage e devolve a URL de download.
  Future<String> uploadAvatar(String userId, Uint8List jpeg) =>
      _avatars.upload(userId, jpeg);

  /// Grava `users/{uid}.avatarUrl`.
  Future<void> updateAvatarUrl(String userId, String avatarUrl) =>
      _merge(userId, <String, dynamic>{'avatarUrl': avatarUrl});

  /// Usuários cujo handle começa por [handlePrefix] (sem o `@`). O handle é
  /// gravado como `@username`, em minúsculo.
  Future<QuerySnapshot<Map<String, dynamic>>> searchByHandlePrefix(
    String handlePrefix, {
    int limit = 20,
  }) {
    return _firestore
        .collection('users')
        .startingWith('handle', '@$handlePrefix')
        .limit(limit)
        .get();
  }
}
