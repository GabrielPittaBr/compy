import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../widgets/empty_state.dart';

/// Destino honesto para funcionalidade que ainda não existe.
///
/// Um botão que não faz nada é pior que um botão ausente: o usuário toca,
/// nada acontece, e passa a desconfiar do resto da tela. Enquanto
/// Configurações e Insígnias não saem do papel, é melhor dizer isso na cara.
///
/// Recebe o [title] em vez de fixar um: a tela é a mesma, mas o cabeçalho
/// precisa confirmar de onde o usuário veio.
class UnderConstructionPage extends StatelessWidget {
  const UnderConstructionPage({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: const SafeArea(
        child: EmptyState(
          icon: Icons.construction_outlined,
          title: AppStrings.underConstructionTitle,
          hint: AppStrings.underConstructionBody,
        ),
      ),
    );
  }
}
