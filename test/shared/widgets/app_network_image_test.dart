import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mvp_compy/core/constants/app_assets.dart';
import 'package:mvp_compy/shared/widgets/app_network_image.dart';

const _capa = AppAssets.soccerBanner;

void main() {
  group('photoUrlFor', () {
    test('pede ao Unsplash o recorte da caixa', () {
      final uri = Uri.parse(photoUrlFor(_capa, const Size(264, 216)));
      expect(uri.path, Uri.parse(_capa).path);
      expect(uri.queryParameters, <String, String>{
        'w': '300',
        'h': '245',
        'fit': 'crop',
      });
    });

    test('nunca pede mais largura do que a URL original', () {
      final uri = Uri.parse(photoUrlFor(_capa, const Size(1080, 608)));
      expect(uri.queryParameters['w'], '600');
      expect(uri.queryParameters['h'], '338');
    });

    test('foto original sem largura também é reduzida', () {
      final url = _capa.split('?').first;
      expect(
        Uri.parse(photoUrlFor(url, const Size(100, 100))).queryParameters['w'],
        '100',
      );
    });

    test('foto de outro endereço, vazia ou inválida fica como está', () {
      for (final url in <String>[
        'https://firebasestorage.googleapis.com/o/users%2Fa.jpg?alt=media&w=9',
        'https://lh3.googleusercontent.com/a/x=s400-c',
        '',
        'http://[inválida',
      ]) {
        expect(photoUrlFor(url, const Size(100, 100)), url);
      }
    });
  });

  test('a decodificação cobre a caixa com foto de até 16:9', () {
    expect(decodeWidthFor(const Size(264, 216)), 384);
    expect(decodeWidthFor(const Size(1080, 608)), 1081);
    expect(decodeWidthFor(Size.zero), 1);
  });

  testWidgets('usa o tamanho da caixa em pixels do aparelho', (tester) async {
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(child: AppNetworkImage(url: _capa, width: 88, height: 72)),
      ),
    );

    final photo = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );
    expect(Uri.parse(photo.imageUrl).queryParameters['w'], '300');
    expect(photo.memCacheWidth, 384);
    expect(tester.getSize(find.byType(CachedNetworkImage)), const Size(88, 72));
  });
}
