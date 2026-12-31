import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mvp_compy/core/constants/app_links.dart';
import 'package:mvp_compy/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:mvp_compy/features/auth/domain/entities/auth_user.dart';

typedef _Docs = Map<String, Map<String, dynamic>>;

const _rede = Duration(milliseconds: 300);

/// Cadastro completo da Ana: perfil, esportes e aceite em dia.
_Docs _completo({String versao = AppLinks.legalVersion}) => <String, Map<String, dynamic>>{
      'users/ana': <String, dynamic>{
        'handle': '@ana',
        'favoriteSports': <String>['futebol'],
      },
      'users/ana/private/consent': <String, dynamic>{
        'termsVersion': versao,
        'birthDate': Timestamp.fromDate(DateTime(2000)),
        'adultAt': Timestamp.fromDate(DateTime(2018)),
      },
    };

class _Conta extends Fake implements User {
  _Conta(this.uid);
  @override
  final String uid;
  @override
  String? get email => '$uid@compy.test';
  @override
  String? get displayName => uid;
  @override
  String? get photoURL => null;
}

class _Auth extends Fake implements FirebaseAuth {
  final StreamController<User?> contas = StreamController<User?>();
  @override
  Stream<User?> userChanges() => contas.stream;
}

/// Firestore com a cópia do aparelho e o servidor separados. [servidor] nulo
/// é estar sem internet.
class _Firestore extends Fake implements FirebaseFirestore {
  _Firestore({this.aparelho = const <String, Map<String, dynamic>>{}, this.servidor});
  final _Docs aparelho;
  final _Docs? servidor;
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      _Colecao(this, path);
}

// ignore: subtype_of_sealed_class, must_be_immutable
class _Colecao extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _Colecao(this.db, this.path);
  final _Firestore db;
  @override
  final String path;
  @override
  DocumentReference<Map<String, dynamic>> doc([String? id]) =>
      _Referencia(db, '$path/$id');
}

// ignore: subtype_of_sealed_class, must_be_immutable
class _Referencia extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _Referencia(this.db, this.path);
  final _Firestore db;
  @override
  final String path;

  @override
  CollectionReference<Map<String, dynamic>> collection(String name) =>
      _Colecao(db, '$path/$name');

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([
    GetOptions? options,
  ]) async {
    if (options?.source == Source.cache) {
      final data = db.aparelho[path];
      if (data == null) {
        throw FirebaseException(plugin: 'firestore', code: 'unavailable');
      }
      return _Documento(data);
    }
    await Future<void>.delayed(_rede);
    if (db.servidor == null) {
      throw FirebaseException(plugin: 'firestore', code: 'unavailable');
    }
    return _Documento(db.servidor![path]);
  }
}

// ignore: subtype_of_sealed_class, must_be_immutable
class _Documento extends Fake
    implements DocumentSnapshot<Map<String, dynamic>> {
  _Documento(this._data);
  final Map<String, dynamic>? _data;
  @override
  bool get exists => _data != null;
  @override
  Map<String, dynamic>? data() => _data;
}

/// Liga o stream e devolve o que ele emitir (usuários e erros, na ordem).
({List<Object?> eventos, _Auth auth}) _ouvir(_Firestore db) {
  final auth = _Auth();
  addTearDown(auth.contas.close);
  final eventos = <Object?>[];
  final assinatura = AuthRemoteDataSource(auth: auth, firestore: db)
      .authState()
      .listen(eventos.add, onError: eventos.add);
  addTearDown(assinatura.cancel);
  return (eventos: eventos, auth: auth);
}

void main() {
  testWidgets('quem já tem cadastro entra sem esperar a rede', (tester) async {
    final app = _ouvir(_Firestore(aparelho: _completo(), servidor: _completo()));
    app.auth.contas.add(_Conta('ana'));
    await tester.pump(const Duration(milliseconds: 50));

    expect((app.eventos.single! as AuthUser).hasCurrentConsent, isTrue);

    // O servidor confirmou o que já estava na tela: nada a emitir.
    await tester.pump(_rede);
    expect(app.eventos, hasLength(1));
  });

  testWidgets('sem internet, entra pela cópia do aparelho', (tester) async {
    final app = _ouvir(_Firestore(aparelho: _completo()));
    app.auth.contas.add(_Conta('ana'));
    await tester.pump(_rede);
    await tester.pump();

    expect(app.eventos.single, isA<AuthUser>());
  });

  testWidgets('o servidor corrige a cópia do aparelho', (tester) async {
    final app = _ouvir(
      _Firestore(aparelho: _completo(), servidor: <String, Map<String, dynamic>>{}),
    );
    app.auth.contas.add(_Conta('ana'));
    await tester.pump(_rede);
    await tester.pump();

    expect(
      app.eventos.map((e) => (e! as AuthUser).hasUsername),
      <bool>[true, false],
    );
  });

  testWidgets('cópia incompleta não decide nada: espera o servidor',
      (tester) async {
    for (final aparelho in <_Docs>[
      <String, Map<String, dynamic>>{},
      _completo()..remove('users/ana/private/consent'),
      _completo(versao: 'versão antiga dos Termos'),
      _completo()..['users/ana']!.remove('favoriteSports'),
    ]) {
      final app = _ouvir(_Firestore(aparelho: aparelho, servidor: _completo()));
      app.auth.contas.add(_Conta('ana'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(app.eventos, isEmpty);

      await tester.pump(_rede);
      final user = app.eventos.single! as AuthUser;
      expect(user.hasUsername, isTrue);
      expect(user.hasCurrentConsent, isTrue);
      expect(user.hasFavoriteSports, isTrue);
    }
  });

  testWidgets('sem cópia e sem internet, a falha chega à splash',
      (tester) async {
    final app = _ouvir(_Firestore());
    app.auth.contas.add(_Conta('ana'));
    await tester.pump(_rede);
    await tester.pump();

    expect(app.eventos.single, isA<ProfileLookupFailedException>());
  });

  testWidgets('sair no meio da leitura vale na hora', (tester) async {
    final app = _ouvir(_Firestore(servidor: _completo()));
    app.auth.contas.add(_Conta('ana'));
    await tester.pump(const Duration(milliseconds: 50));
    app.auth.contas.add(null);
    await tester.pump(const Duration(milliseconds: 50));
    expect(app.eventos, <Object?>[null]);

    // A leitura de quem saiu termina depois e não traz a pessoa de volta.
    await tester.pump(_rede);
    expect(app.eventos, <Object?>[null]);
  });
}
