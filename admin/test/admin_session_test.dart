import 'dart:async';

import 'package:compy_admin/features/auth/presentation/admin_auth_feature.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

const _admin = AdminAuthCandidate(
  uid: 'admin',
  email: 'admin@example.com',
  emailVerified: true,
  providerIds: <String>{'password'},
  claims: <String, Object?>{'admin': true},
);

/// Como o Firebase: avisa a sessão atual a quem se inscreve e cada mudança.
class _Gateway implements AdminAuthGateway {
  _Gateway({this.candidate});

  AdminAuthCandidate? candidate;
  int validacoes = 0;
  final StreamController<void> _mudancas = StreamController<void>.broadcast();

  @override
  Stream<void> get authStateChanges async* {
    yield null;
    yield* _mudancas.stream;
  }

  @override
  Future<void> useSessionPersistence() async {}

  @override
  Future<AdminAuthCandidate?> refreshCurrentSession() async {
    validacoes++;
    await Future<void>.delayed(const Duration(milliseconds: 1));
    return candidate;
  }

  @override
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    candidate = _admin;
    _mudancas.add(null);
  }

  @override
  Future<void> signOut() async {
    candidate = null;
    _mudancas.add(null);
  }
}

class _Conta extends Fake implements User {
  _Conta(this.uid, {this.admin = true});
  @override
  final String uid;
  final bool admin;
  final Completer<void> conferida = Completer<void>();
  final Completer<void> renovado = Completer<void>();
  bool pediuToken = false;

  @override
  Future<void> reload() => conferida.future;
  @override
  Future<IdTokenResult> getIdTokenResult([bool forceRefresh = false]) async {
    pediuToken = forceRefresh;
    await renovado.future;
    return _Token(<String, dynamic>{'admin': admin});
  }

  @override
  String? get email => '$uid@example.com';
  @override
  bool get emailVerified => true;
  @override
  List<UserInfo> get providerData => const <UserInfo>[];
}

class _Token extends Fake implements IdTokenResult {
  _Token(this.claims);
  @override
  final Map<String, dynamic>? claims;
}

class _Auth extends Fake implements FirebaseAuth {
  _Auth(this.currentUser);
  @override
  User? currentUser;
}

void main() {
  group('AdminAuthController', () {
    test('abrir o painel valida a sessão uma vez só', () async {
      final gateway = _Gateway(candidate: _admin);
      final controller = AdminAuthController(gateway);
      await controller.start();
      await pumpEventQueue();

      expect(controller.state, AdminAccessState.authorized);
      expect(gateway.validacoes, 1);
      controller.dispose();
    });

    test('entrar valida uma vez só e a tela não volta a carregar', () async {
      final gateway = _Gateway();
      final controller = AdminAuthController(gateway);
      await controller.start();
      await pumpEventQueue();
      gateway.validacoes = 0;
      final estados = <AdminAccessState>[];
      controller.addListener(() {
        if (estados.lastOrNull != controller.state) {
          estados.add(controller.state);
        }
      });

      await controller.signIn(email: 'admin@example.com', password: 'x');
      await pumpEventQueue();

      expect(gateway.validacoes, 1);
      expect(estados, <AdminAccessState>[
        AdminAccessState.signedOut,
        AdminAccessState.loading,
        AdminAccessState.authorized,
      ]);
      controller.dispose();
    });

    test('uma mudança depois da validação é conferida de novo', () async {
      final gateway = _Gateway(candidate: _admin);
      final controller = AdminAuthController(gateway);
      await controller.start();
      await pumpEventQueue();

      // Sessão derrubada por fora do botão Sair.
      await gateway.signOut();
      await Future<void>.delayed(const Duration(milliseconds: 5));

      expect(controller.state, AdminAccessState.signedOut);
      expect(gateway.validacoes, 2);
      controller.dispose();
    });
  });

  group('FirebaseAdminAuthGateway.refreshCurrentSession', () {
    test('confere a conta e renova o token ao mesmo tempo', () async {
      final conta = _Conta('admin');
      final sessao =
          FirebaseAdminAuthGateway(_Auth(conta)).refreshCurrentSession();
      await pumpEventQueue();
      expect(conta.pediuToken, isTrue, reason: 'a conta ainda não respondeu');

      conta.conferida.complete();
      conta.renovado.complete();
      expect((await sessao)!.claims['admin'], isTrue);
    });

    test('se uma das duas falhar, não há sessão', () async {
      for (final falhaNaConta in <bool>[true, false]) {
        final conta = _Conta('admin');
        final sessao =
            FirebaseAdminAuthGateway(_Auth(conta)).refreshCurrentSession();
        (falhaNaConta ? conta.conferida : conta.renovado)
            .completeError(StateError('conta desativada'));
        (falhaNaConta ? conta.renovado : conta.conferida).complete();
        await expectLater(sessao, throwsA(anything));
      }
    });

    test('conta trocada no meio não herda o claim da anterior', () async {
      final admin = _Conta('admin');
      final auth = _Auth(admin);
      final sessao = FirebaseAdminAuthGateway(auth).refreshCurrentSession();
      auth.currentUser = _Conta('outra', admin: false);
      admin.conferida.complete();
      admin.renovado.complete();

      expect(await sessao, isNull);
    });
  });
}
