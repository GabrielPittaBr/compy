import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mvp_compy/features/profile/domain/entities/user_profile.dart';
import 'package:mvp_compy/features/profile/presentation/first_profile.dart';
import 'package:mvp_compy/features/profile/presentation/providers/profile_providers.dart';
import 'package:mvp_compy/shared/models/user_summary.dart';

UserProfile _perfil(String bio) => UserProfile(
      summary: const UserSummary(
        id: 'eu',
        name: 'Ana',
        handle: '@ana',
        avatarUrl: '',
      ),
      bio: bio,
      favoriteSports: const [],
      badges: const [],
      friends: const [],
      gallery: const [],
    );

class _Formulario extends ConsumerStatefulWidget {
  const _Formulario();

  @override
  ConsumerState<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends ConsumerState<_Formulario> {
  final _bio = TextEditingController();

  @override
  void initState() {
    super.initState();
    onFirstProfile(ref, (profile) => setState(() => _bio.text = profile.bio));
  }

  @override
  void dispose() {
    _bio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Material(child: TextField(controller: _bio));
}

void main() {
  for (final emCache in <bool>[true, false]) {
    testWidgets(
        'perfil reemitido não apaga o que foi digitado '
        '(${emCache ? 'já em cache' : 'chega depois'})', (tester) async {
      var bio = 'gosto de vôlei';
      final container = ProviderContainer(overrides: <Override>[
        currentProfileProvider.overrideWith((ref) async => _perfil(bio)),
      ]);
      addTearDown(container.dispose);
      if (emCache) await container.read(currentProfileProvider.future);

      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: _Formulario()),
      ));
      await tester.pumpAndSettle();
      expect(find.text('gosto de vôlei'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'agora é basquete');
      bio = 'outra coisa';
      container.invalidate(currentProfileProvider);
      await container.read(currentProfileProvider.future);
      await tester.pumpAndSettle();

      expect(find.text('agora é basquete'), findsOneWidget);
    });
  }
}
