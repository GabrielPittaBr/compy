import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mvp_compy/shared/widgets/osm_map.dart';

/// Servidor de tiles: manda a logo e, para quem já tem a versão atual,
/// responde 304 sem o arquivo, como o do OpenStreetMap.
class _Servidor extends FileService {
  _Servidor(this.valeAte);
  final DateTime valeAte;
  final List<String> pedidos = <String>[];
  Map<String, String>? cabecalhos;

  /// A reconferência do tile vencido roda por trás da imagem já mostrada:
  /// espera pelo pedido em si, e não por um tempo.
  Future<void> esperar(int quantos) async {
    while (pedidos.length < quantos) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    pedidos.add(url);
    cabecalhos = headers;
    return headers?[HttpHeaders.ifNoneMatchHeader] == _versao
        ? _Resposta(const Stream<List<int>>.empty(), 304, valeAte)
        : _Resposta(File('assets/images/logo.png').openRead(), 200, valeAte);
  }
}

const String _versao = '"v1"';

class _Resposta implements FileServiceResponse {
  _Resposta(this.content, this.statusCode, this.validTill);
  @override
  final Stream<List<int>> content;
  @override
  final int statusCode;
  @override
  final DateTime validTill;
  @override
  int? get contentLength => null;
  @override
  String? get eTag => _versao;
  @override
  String get fileExtension => '.png';
}

/// Abre o mapa do zero, como num app recém-iniciado: nada na memória e outro
/// gerenciador sobre a mesma pasta do aparelho. Fecha depois que o servidor
/// tiver recebido [pedidos] ao todo.
Future<void> _abrirMapa(_Servidor servidor, {required int pedidos}) async {
  imageCache.clear();
  imageCache.clearLiveImages();
  final guardados =
      CacheManager(Config('tiles-de-teste', fileService: servidor));
  final camada = TileLayer(
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    userAgentPackageName: 'br.com.compy.app',
    tileProvider: StoredTileProvider(guardados),
  );
  final carregou = Completer<void>();
  camada.tileProvider
      .getImage(const TileCoordinates(5880, 9535, 14), camada)
      .resolve(ImageConfiguration.empty)
      .addListener(
        ImageStreamListener(
          (_, __) => carregou.isCompleted ? null : carregou.complete(),
          onError: (erro, _) => carregou.completeError(erro),
        ),
      );
  await carregou.future;
  await servidor.esperar(pedidos);
  await pumpEventQueue();
  await guardados.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory aparelho;

  setUp(() {
    aparelho = Directory.systemTemp.createTempSync('compy_tiles');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => aparelho.path,
    );
  });
  tearDown(() => aparelho.deleteSync(recursive: true));

  test('reabrir o app não baixa o mapa de novo', () async {
    final servidor = _Servidor(DateTime.now().add(const Duration(hours: 11)));
    await _abrirMapa(servidor, pedidos: 1);
    expect(servidor.pedidos,
        <String>['https://tile.openstreetmap.org/14/5880/9535.png']);
    expect(servidor.cabecalhos!['User-Agent'], contains('br.com.compy.app'));

    await _abrirMapa(servidor, pedidos: 1);
    expect(servidor.pedidos, hasLength(1));
  });

  test('passado o prazo do servidor, confere de novo', () async {
    final servidor =
        _Servidor(DateTime.now().subtract(const Duration(minutes: 1)));
    await _abrirMapa(servidor, pedidos: 1);
    await _abrirMapa(servidor, pedidos: 2);
    // Só pergunta se mudou; o arquivo não vem de novo.
    expect(servidor.cabecalhos![HttpHeaders.ifNoneMatchHeader], _versao);
  });
}
