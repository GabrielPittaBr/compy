import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Deixa `build/web` pronto para publicar. Uso, depois de `flutter build web`:
/// `dart run tool/prepare_release.dart build/web`.
void main(List<String> args) {
  final id = prepareRelease(Directory(args.single));
  stdout.writeln('Release $id pronta em ${args.single}.');
}

/// Leva o app e os assets para uma pasta com o nome do próprio conteúdo,
/// `release/<id>/`, e devolve o id.
///
/// Quando o conteúdo muda, o endereço muda. Por isso o navegador pode guardar
/// essa pasta para sempre (regra em `firebase.json`) e, nas visitas seguintes,
/// só pergunta pela página.
String prepareRelease(Directory build) {
  final app = File('${build.path}/main.dart.js');
  final assets = Directory('${build.path}/assets');
  if (!app.existsSync() || !assets.existsSync()) {
    throw StateError(
      'Sem build novo em ${build.path}. Rode `flutter build web` antes.',
    );
  }
  final index = File('${build.path}/index.html');
  final page = index.readAsStringSync();
  if (_loaderCall.allMatches(page).length != 1) {
    throw StateError(
      'O index.html não traz o carregador do Flutter como esperado.',
    );
  }

  final id = _contentId(build, <File>[
    app,
    ...assets.listSync(recursive: true).whereType<File>(),
  ]);
  // O build do Flutter não apaga a pasta da release anterior.
  final releases = Directory('${build.path}/release');
  if (releases.existsSync()) releases.deleteSync(recursive: true);
  final release = Directory('${releases.path}/$id')
    ..createSync(recursive: true);
  app.renameSync('${release.path}/main.dart.js');
  assets.renameSync('${release.path}/assets');

  final base = jsonEncode('/release/$id/');
  index.writeAsStringSync(
    page.replaceFirst(
      _loaderCall,
      '$_loaderCall\n  config: {entrypointBaseUrl: $base, assetBase: $base},',
    ),
  );
  return id;
}

const String _loaderCall = '_flutter.loader.load({';

String _contentId(Directory build, List<File> files) {
  final contents = <String>[
    for (final file in files)
      '${file.path.substring(build.path.length).replaceAll(r'\', '/')} '
          '${sha256.convert(file.readAsBytesSync())}',
  ]..sort();
  return sha256
      .convert(utf8.encode(contents.join('\n')))
      .toString()
      .substring(0, 12);
}
