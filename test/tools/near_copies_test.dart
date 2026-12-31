import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tools/near-copies/accepted.dart';
import '../../tools/near-copies/near_copies.dart';

/// Os pares de [dart], cada um como "nome ~ nome".
List<String> _pairsIn(String dart, {String file = 'lib/a.dart'}) => <String>[
      for (final pair in nearCopies(snippetsIn(file, dart)))
        (<String>[pair.a.name, pair.b.name]..sort()).join(' ~ '),
    ];

const String _loadEvents = r'''
  Future<List<Event>> loadEvents(String uid) async {
    // Quem criou vê tudo.
    final snapshot = await _firestore
        .collection('events')
        .where('creator', isEqualTo: uid)
        .orderBy('date')
        .limit(20)
        .get();
    return snapshot.docs.map((doc) => Event.from(doc.id, doc.data())).toList();
  }
''';

void main() {
  group('repositório', () {
    late final List<NearCopy> found =
        nearCopiesInRepository(Directory.current.path);

    test('ninguém escreveu de novo o que já existe', () {
      final fresh =
          found.where((pair) => !acceptedNearCopies.containsKey(pair.key));

      expect(
        fresh.map((pair) => '\n$pair'),
        isEmpty,
        reason: 'Trechos quase iguais. Use a peça que já existe ou junte os '
            'dois numa só e registre em docs/pecas-reutilizaveis.md. Se a '
            'semelhança for só de forma, ponha o par e o motivo em '
            'tools/near-copies/accepted.dart.',
      );
    });

    test('todo par aceito ainda existe', () {
      final keys = <String>{for (final pair in found) pair.key};

      expect(
        acceptedNearCopies.keys.where((key) => !keys.contains(key)),
        isEmpty,
        reason: 'Pares que deixaram de se parecer: tire de '
            'tools/near-copies/accepted.dart.',
      );
    });
  });

  group('detector', () {
    test('acha a cópia com outro nome, outros textos e outro comentário', () {
      final copy = _loadEvents
          .replaceAll('loadEvents', '_myEvents')
          .replaceAll("'creator'", "'organizer'")
          .replaceAll('limit(20)', 'limit(50)')
          .replaceAll('// Quem criou vê tudo.', '');

      expect(
        _pairsIn('class A {$_loadEvents}\n$copy'),
        <String>['A.loadEvents ~ _myEvents'],
      );
    });

    test('não junta trechos que só usam as mesmas palavras', () {
      expect(
        _pairsIn('''
          class A {$_loadEvents}
          class B {
            Future<void> removeEvents(String uid, List<Event> events) async {
              for (final event in events) {
                if (event.creator != uid) continue;
                await _firestore.collection('events').doc(event.id).delete();
              }
            }
          }
        '''),
        isEmpty,
      );
    });

    test('trecho curto só conta quando é praticamente igual', () {
      const short = '''
        String first(String input) {
          if (input.isEmpty) return input;
          return input[0].toUpperCase() + input.substring(1);
        }
      ''';

      expect(
        _pairsIn('$short ${short.replaceAll('first', 'second')}'),
        <String>['first ~ second'],
      );
      expect(
        _pairsIn('$short ${short.replaceAll('first', 'second').replaceAll(
              'input.isEmpty',
              'input.length < 2',
            )}'),
        isEmpty,
      );
      expect(_pairsIn('int one() => 1; int two() => 2;'), isEmpty);
    });

    test('de duas classes copiadas, mostra as classes e não cada método', () {
      expect(
        _pairsIn('class A {$_loadEvents}\nclass B {$_loadEvents}'),
        <String>['A ~ B'],
      );
    });

    test('texto com chaves, aspas e interpolação não confunde a leitura', () {
      const source = r'''
        @Deprecated('use { outra')
        String a(Map<String, int> m) => '${m['}'] ?? "{"} \' {';
        final RegExp b = RegExp(r'\');
        const String c = """ " { """;
        /* { */ ({int x, int y}) d() { return (x: 1, y: 2); }
        extension E on String { String get f => this; }
        final g = <int>{1};
        abstract interface class H { void i(); }
      ''';

      expect(
        snippetsIn('lib/a.dart', source).map((snippet) => snippet.name),
        <String>['a', 'b', 'c', 'd', 'E', 'E.f', 'g', 'H', 'H.i'],
      );
    });

    test('entende TypeScript', () {
      const source = r'''
        import { x } from './x.js';
        export const pattern = /["'{/]/u;
        export async function save(id: string): Promise<{ ok: boolean }> {
          return { ok: `${id}}`.length / 2 > 1 };
        }
        export interface Gateway { read(id: string): Promise<void>; }
      ''';

      expect(
        snippetsIn('functions/src/a.ts', source).map((snippet) => snippet.name),
        <String>['pattern', 'save', 'Gateway', 'Gateway.read'],
      );
    });

    test('diz a linha de cada trecho', () {
      final lines =
          snippetsIn('lib/a.dart', '\nint a = 1;\n\n/* \n */\nint b() {\n}')
              .map((snippet) => snippet.line);

      expect(lines, <int>[2, 6]);
    });
  });
}
