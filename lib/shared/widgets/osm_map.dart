import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';

/// Tiles do OpenStreetMap, comuns a todos os mapas do app.
///
/// A política de uso dos tiles da OSMF pede um User-Agent que identifique o
/// app: é o pacote publicado, `br.com.compy.app` (antes ia `br.com.compy.mvp`).
/// Pede também que os tiles fiquem guardados no aparelho, para não baixar de
/// novo o mesmo mapa a cada abertura do app. Na web quem guarda é o navegador.
TileLayer osmTileLayer() => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'br.com.compy.app',
      tileProvider: kIsWeb ? null : StoredTileProvider(_osmTiles),
    );

/// Separado do cache das fotos, que guarda só 200 arquivos: um passeio pelo
/// mapa expulsaria todas. Mil tiles são cerca de 15 MB, na pasta de cache que
/// o Android pode limpar.
final CacheManager _osmTiles =
    CacheManager(Config('osmTiles', maxNrOfCacheObjects: 1000));

/// Busca o tile no aparelho antes de ir à rede. Passado o prazo que o servidor
/// deu, mostra o guardado na hora e confere por trás se ele mudou.
@visibleForTesting
class StoredTileProvider extends TileProvider {
  StoredTileProvider(this._store);

  final BaseCacheManager _store;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      CachedNetworkImageProvider(
        getTileUrl(coordinates, options),
        headers: headers,
        cacheManager: _store,
      );
}

/// "© OpenStreetMap contributors", sempre visível no canto do mapa, como
/// exigem a licença ODbL e as diretrizes de atribuição da OSMF. Vai como
/// filho do `FlutterMap`, logo depois de [osmTileLayer]. Em mapa estreito ou
/// com texto ampliado, encolhe em vez de transbordar.
class OsmAttribution extends StatelessWidget {
  const OsmAttribution({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomRight,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: GestureDetector(
          onTap: () => launchUrl(
            Uri.parse('https://www.openstreetmap.org/copyright'),
            mode: LaunchMode.externalApplication,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '© ${AppStrings.mapsAttribution}',
                  maxLines: 1,
                  style: TextStyle(fontSize: 10, color: AppColors.onSurface),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
