import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Foto da rede, baixada e decodificada no tamanho em que aparece.
///
/// As capas são URLs do Unsplash com 600 px de largura, e a mesma foto servia
/// o banner do evento e o círculo de 72 px da Home. Aqui o Unsplash já manda
/// o recorte da caixa. Foto de outro endereço vem inteira, mas só ocupa na
/// memória o tamanho da caixa.
///
/// A caixa precisa ter tamanho definido: por [width] e [height] ou pelo pai.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    required this.url,
    this.width,
    this.height,
    this.fallback,
    this.fallbackWhileLoading = false,
    super.key,
  });

  final String url;
  final double? width;
  final double? height;

  /// Aparece no lugar da foto que não carregou, no centro da caixa cinza.
  final Widget? fallback;

  /// Mostra o [fallback] também durante a espera, em vez da caixa vazia.
  final bool fallbackWhileLoading;

  @override
  Widget build(BuildContext context) {
    final failed = _box(fallback);
    final loading = fallbackWhileLoading ? failed : _box(null);
    return SizedBox(
      width: width,
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final box =
              constraints.biggest * MediaQuery.devicePixelRatioOf(context);
          return CachedNetworkImage(
            imageUrl: photoUrlFor(url, box),
            memCacheWidth: decodeWidthFor(box),
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            fit: BoxFit.cover,
            placeholder: (_, __) => loading,
            errorWidget: (_, __, ___) => failed,
          );
        },
      ),
    );
  }

  static Widget _box(Widget? child) => ColoredBox(
        color: AppColors.surfaceMuted,
        child: Center(child: child),
      );
}

/// [url] recortada para uma caixa de [box] pixels, se for do Unsplash, o único
/// que recorta pela URL. Nunca pede mais largura do que a [url] já pedia: a
/// foto não pode ficar mais pesada do que era.
@visibleForTesting
String photoUrlFor(String url, Size box) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.host != 'images.unsplash.com' || box.isEmpty) {
    return url;
  }
  // De 50 em 50, para redimensionar a janela na web não pedir uma foto por
  // pixel.
  final needed = (box.width / 50).ceil() * 50;
  final original = int.tryParse(uri.queryParameters['w'] ?? '') ?? needed;
  final width = math.min(needed, original);
  return uri.replace(queryParameters: <String, String>{
    ...uri.queryParameters,
    'w': '$width',
    'h': '${(width * box.height / box.width).round()}',
    'fit': 'crop',
  }).toString();
}

/// Largura de decodificação que ainda cobre a [box] com uma foto de até 16:9.
/// A altura acompanha a proporção da foto, que aqui não se conhece.
@visibleForTesting
int decodeWidthFor(Size box) =>
    math.max(1, math.max(box.width, box.height * 16 / 9).ceil());
