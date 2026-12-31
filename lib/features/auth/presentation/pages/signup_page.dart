import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/age_rules.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../auth_errors.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_form_page.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/legal_consent_fields.dart';
import '../widgets/registration_fields.dart';

/// Tela de cadastro manual — foto (opcional), Nome, Username, E-mail, Senha,
/// data de nascimento e o aceite dos Termos (chore/lgpd).
class SignupPage extends ConsumerStatefulWidget {
  const SignupPage({super.key, this.initialEmail});

  /// E-mail já digitado no login que falhou. Só ele vem preenchido.
  final String? initialEmail;

  @override
  ConsumerState<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends ConsumerState<SignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  late final _emailController = TextEditingController(text: widget.initialEmail);
  final _passwordController = TextEditingController();
  final _birthDateController = TextEditingController();

  /// JPEG já recortado; só é enviado junto com o cadastro.
  Uint8List? _photo;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _birthDateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    showAuthErrors(context, ref);

    final bool isLoading = authState.isLoading;

    return AuthFormPage(
      formKey: _formKey,
      appBar: AppBar(
        title: Text(AppStrings.authSignupTitle),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
      ),
      children: <Widget>[
        PhotoAndNameFields(
          nameController: _nameController,
          photo: _photo,
          busy: isLoading,
          onPhotoChanged: (photo) => setState(() => _photo = photo),
        ),
        const SizedBox(height: 12),
        UsernameField(
          hint: AppStrings.authUsername,
          controller: _usernameController,
        ),
        const SizedBox(height: 12),

        // E-mail
        AuthTextField(
          hint: AppStrings.authEmail,
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          validator: (v) {
            if (v == null || v.trim().isEmpty) return AppStrings.authErrorEmailInvalid;
            if (!v.contains('@')) return AppStrings.authErrorEmailInvalid;
            return null;
          },
        ),
        const SizedBox(height: 12),

        // Senha
        AuthTextField(
          hint: AppStrings.authPassword,
          controller: _passwordController,
          obscureText: true,
          textInputAction: TextInputAction.next,
          validator: (v) =>
              (v == null || v.length < 6) ? AppStrings.authErrorPasswordShort : null,
        ),
        const SizedBox(height: 12),

        // Data de nascimento e aceite (LGPD, ECA Digital)
        BirthDateField(
          controller: _birthDateController,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: 8),
        LegalAcceptanceField(),
        const SizedBox(height: 20),
        PrimaryButton(
          label: AppStrings.authSignupButton,
          busy: isLoading,
          onPressed: _submit,
        ),
        const SizedBox(height: 16),

        // Já tenho conta
        Center(
          child: TextButton(
            onPressed: isLoading ? null : () => context.pop(),
            child: Text(
              AppStrings.authAlreadyHaveAccount,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    decoration: TextDecoration.underline,
                    color: AppColors.onSurfaceMuted,
                  ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await ref.read(authControllerProvider.notifier).signUpWithEmail(
          name: _nameController.text.trim(),
          username: _usernameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          birthDate: AgeRules.parseBirthDate(_birthDateController.text)!,
          photo: _photo,
        );
  }
}
