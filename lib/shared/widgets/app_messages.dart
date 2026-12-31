import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Avisos curtos no rodapé da tela. Use estes dois em vez de montar o
/// `SnackBar`, para uma falha ter a mesma cara em qualquer tela.
///
/// É extensão do messenger, e não do contexto, porque a tela pode fechar
/// durante um `await`: guarde `ScaffoldMessenger.of(context)` antes dele.
extension AppMessages on ScaffoldMessengerState {
  /// Aviso comum.
  void showNotice(String text) => showSnackBar(SnackBar(content: Text(text)));

  /// Falha, em vermelho.
  void showError(String text) => showSnackBar(
        SnackBar(content: Text(text), backgroundColor: AppColors.error),
      );
}
