import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Tela de formulário da entrada no app (cadastro, username, aceite): fundo,
/// margens e rolagem, para caber em tela pequena com o teclado aberto.
class AuthFormPage extends StatelessWidget {
  const AuthFormPage({
    required this.appBar,
    required this.formKey,
    required this.children,
    super.key,
  });

  final PreferredSizeWidget appBar;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBar,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
