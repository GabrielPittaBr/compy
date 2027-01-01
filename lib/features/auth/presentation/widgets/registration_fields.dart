import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/username_rules.dart';
import '../../../../shared/widgets/avatar_picker.dart';
import 'auth_text_field.dart';

/// Foto (opcional) e nome, iguais no cadastro por e-mail e no primeiro login
/// com Google. Sem foto, a inicial acompanha o nome que está sendo digitado.
class PhotoAndNameFields extends StatelessWidget {
  const PhotoAndNameFields({
    required this.nameController,
    required this.photo,
    required this.onPhotoChanged,
    required this.busy,
    this.photoUrl,
    super.key,
  });

  final TextEditingController nameController;

  /// JPEG já recortado; quem chama só o envia junto com o cadastro.
  final Uint8List? photo;

  /// Foto sugerida pelo Google, enquanto [photo] for `null`.
  final String? photoUrl;

  /// Recebe a foto escolhida, ou `null` quando a pessoa a remove.
  final ValueChanged<Uint8List?> onPhotoChanged;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ListenableBuilder(
          listenable: nameController,
          builder: (_, __) => AvatarPicker(
            name: nameController.text,
            photoUrl: photoUrl,
            photoBytes: photo,
            busy: busy,
            onPicked: onPhotoChanged,
            onRemoved: () => onPhotoChanged(null),
          ),
        ),
        const SizedBox(height: 16),
        AuthTextField(
          hint: AppStrings.authName,
          controller: nameController,
          keyboardType: TextInputType.name,
          textInputAction: TextInputAction.next,
          maxLength: kMaxDisplayNameLength,
          validator: (v) => (v == null || v.trim().isEmpty)
              ? AppStrings.authErrorNameEmpty
              : null,
        ),
      ],
    );
  }
}

/// Username com as regras de [UsernameRules].
class UsernameField extends StatelessWidget {
  const UsernameField({
    required this.hint,
    required this.controller,
    super.key,
  });

  final String hint;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return AuthTextField(
      hint: hint,
      controller: controller,
      textInputAction: TextInputAction.next,
      maxLength: UsernameRules.maxLength,
      inputFormatters: UsernameRules.inputFormatters,
      validator: UsernameRules.validate,
    );
  }
}
