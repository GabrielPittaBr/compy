import 'dart:convert';
import 'dart:io';

import 'package:compy_admin/core/constants/admin_strings.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/prepare_release.dart';

void main() {
  late Directory build;

  /// Um `build/web` como o Flutter entrega, com o conteúdo dado.
  void flutterBuild({String app = 'app', String font = 'fonte'}) {
    File('${build.path}/index.html').writeAsStringSync(
      '<script>_flutter.loader.load({\n  serviceWorkerSettings: {}});</script>',
    );
    File('${build.path}/main.dart.js').writeAsStringSync(app);
    File('${build.path}/assets/fonts/a.ttf')
      ..createSync(recursive: true)
      ..writeAsStringSync(font);
  }

  setUp(() => build = Directory.systemTemp.createTempSync('compy_release'));
  tearDown(() => build.deleteSync(recursive: true));

  test('leva app e assets para a pasta da release e aponta a página', () {
    flutterBuild();
    final id = prepareRelease(build);

    expect(File('${build.path}/main.dart.js').existsSync(), isFalse);
    expect(
      File('${build.path}/release/$id/main.dart.js').readAsStringSync(),
      'app',
    );
    expect(
      File('${build.path}/release/$id/assets/fonts/a.ttf').existsSync(),
      isTrue,
    );
    final page = File('${build.path}/index.html').readAsStringSync();
    expect(page, contains('entrypointBaseUrl: "/release/$id/"'));
    expect(page, contains('assetBase: "/release/$id/"'));
    expect(page, contains('serviceWorkerSettings'));
  });

  test('o endereço só muda quando o conteúdo muda', () {
    flutterBuild();
    final first = prepareRelease(build);
    flutterBuild();
    expect(prepareRelease(build), first);

    flutterBuild(app: 'app novo');
    final newApp = prepareRelease(build);
    expect(newApp, isNot(first));
    flutterBuild(app: 'app novo', font: 'fonte nova');
    final newFont = prepareRelease(build);
    expect(newFont, isNot(newApp));

    // A pasta da release anterior não vai junto.
    final releases = Directory('${build.path}/release').listSync();
    expect(releases, hasLength(1));
    expect(releases.single.path, endsWith(newFont));
  });

  test('sem build novo, ou com um index.html diferente, para com erro', () {
    expect(() => prepareRelease(build), throwsStateError);
    flutterBuild();
    File('${build.path}/index.html').writeAsStringSync('<body></body>');
    expect(() => prepareRelease(build), throwsStateError);
  });

  test('o Hosting guarda só a pasta das releases', () {
    final config = jsonDecode(
      File('../firebase.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final admin = (config['hosting'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .singleWhere((site) => site['target'] == 'admin');
    final rules = <String, String>{
      for (final rule
          in (admin['headers'] as List<dynamic>).cast<Map<String, dynamic>>())
        rule['source'] as String:
            ((rule['headers'] as List<dynamic>).single
                    as Map<String, dynamic>)['value']
                as String,
    };
    // A última regra que casa é a que vale: a geral vem antes.
    expect(rules.keys, <String>['**', '/release/**']);
    expect(rules['**'], contains('must-revalidate'));
    expect(rules['/release/**'], contains('immutable'));
    // Arquivo de uma release antiga responde 404, não a página.
    expect(
      (admin['rewrites'] as List<dynamic>).single,
      containsPair('source', '!/release/**'),
    );
  });

  test('a tela de abertura diz o mesmo que a primeira tela do app', () {
    final page = File('web/index.html').readAsStringSync();
    expect(page, contains(AdminStrings.initializingTitle));
    expect(page, contains(AdminStrings.initializingBody));
    expect('{{flutter_bootstrap_js}}'.allMatches(page), hasLength(1));
  });
}
