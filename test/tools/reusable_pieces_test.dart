import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tools/near-copies/near_copies.dart';

const String _catalogPath = 'docs/pecas-reutilizaveis.md';

/// Tudo o que é público nestas pastas é para ser reaproveitado.
const List<String> _sharedFolders = <String>[
  'lib/core',
  'lib/shared',
  'admin/lib/core',
  'gestor/lib/core',
];

/// Um nome sozinho entre crases: `capitalize`, `SectionTitle.small`.
final RegExp _citedName = RegExp(r'`(\w+(?:\.\w+)?)`');
final RegExp _link = RegExp(r'\[([^\]]+)\]\(([^)#]+)\)');

/// As peças de `functions/src` moram ao lado das Functions; o que as separa é
/// o `index.ts`, que só publica Functions.
Map<String, String> _sharedFunctionsPieces() {
  final index = File('functions/src/index.ts').readAsStringSync();
  final exported = RegExp(r'^export (?:async )?(?:function|const|class) (\w+)',
      multiLine: true);
  return <String, String>{
    for (final file in Directory('functions/src').listSync().whereType<File>())
      if (!_isFunction(file, index))
        for (final match in exported.allMatches(file.readAsStringSync()))
          match[1]!: _slashes(file.path),
  };
}

bool _isFunction(File file, String index) {
  final module = _slashes(file.path).split('/').last.replaceAll('.ts', '.js');
  return module == 'index.js' ||
      module != 'config.js' && index.contains("from './$module'");
}

String _slashes(String path) => path.replaceAll(r'\', '/');

void main() {
  final catalog = File(_catalogPath).readAsStringSync();
  final cited = <String>{
    for (final match in _citedName.allMatches(catalog)) match[1]!,
  };
  final declaredIn = <String, Set<String>>{};
  for (final folder in productFolders) {
    for (final snippet in snippetsInFolder(Directory.current.path, folder)) {
      declaredIn.putIfAbsent(snippet.file, () => <String>{})
        ..add(snippet.name)
        ..add(snippet.name.split('.').last);
    }
  }

  test('toda peça compartilhada está no catálogo', () {
    final shared = <String, String>{
      ..._sharedFunctionsPieces(),
      for (final folder in _sharedFolders)
        for (final snippet in snippetsInFolder(Directory.current.path, folder))
          if (!snippet.name.contains('.') && !snippet.name.startsWith('_'))
            snippet.name: snippet.file,
    };

    expect(
      <String>[
        for (final MapEntry(key: name, value: file) in shared.entries)
          if (!cited.contains(name)) '$name ($file)',
      ],
      isEmpty,
      reason: 'Acrescente em $_catalogPath, na linha do que a peça resolve. '
          'Se ela só serve ao próprio arquivo, deixe-a privada.',
    );
  });

  test('o catálogo não cita peça que não existe mais', () {
    final declared = <String>{for (final names in declaredIn.values) ...names};

    expect(
      cited.where((name) => !declared.contains(name)),
      isEmpty,
      reason: 'Atualize $_catalogPath: a peça mudou de nome ou saiu.',
    );
  });

  test('todo link do catálogo leva ao arquivo que declara a peça', () {
    final wrong = <String>[];
    for (final match in _link.allMatches(catalog)) {
      final path = Uri.parse('docs/').resolve(match[2]!).path;
      final names = _citedName.allMatches(match[1]!).map((name) => name[1]!);
      final exists = File(path).existsSync();
      if (!exists || !names.every(declaredIn[path]?.contains ?? (_) => false)) {
        wrong.add(match[0]!);
      }
    }

    expect(wrong, isEmpty);
  });
}
