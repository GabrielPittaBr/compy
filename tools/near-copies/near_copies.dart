// Procura código quase igual dentro de cada pacote do repositório.
//
//   dart tools/near-copies/near_copies.dart
//
// Mostra os pares novos e sai com erro se houver algum. O mesmo teste roda no
// CI, em `test/tools/near_copies_test.dart`. Só usa `dart:io`, então dispensa
// `pub get`.
//
// Como compara: cada classe, método e função vira uma lista de tokens, sem
// comentários e com todo texto e todo número trocados por um marcador. A
// semelhança é a parte das sequências de quatro tokens que os dois trechos têm
// em comum (coeficiente de Dice): 1 é igual, 0 é nada em comum.
import 'dart:io';

import 'accepted.dart';

/// As pastas de código do produto. Uma não importa a outra, então só faz
/// sentido procurar cópias dentro de cada uma.
const List<String> productFolders = <String>[
  'lib',
  'admin/lib',
  'gestor/lib',
  'functions/src',
];

/// Trecho menor que isso se repete por ser linguagem, não por ser cópia.
const int _fewestTokens = 30;

/// Semelhança a partir da qual dois trechos são quase iguais. Num trecho curto
/// a coincidência é fácil, então ele precisa ser praticamente idêntico.
///
/// Os cortes vêm da limpeza de 12/2026: a partir de 40 tokens e 0.75, 44 dos
/// 51 pares encontrados eram cópia de verdade; abaixo disso a proporção caía.
double _threshold(int tokens) => tokens < 40 ? 0.95 : 0.75;

/// Classe, método ou função.
final class Snippet {
  Snippet({
    required this.file,
    required this.name,
    required this.line,
    required this.isType,
    required this.tokens,
  });

  final String file;

  /// `Classe`, `Classe.metodo` ou `funcao`.
  final String name;
  final int line;

  /// Classe, mixin, enum, extensão ou interface.
  final bool isType;
  final List<String> tokens;

  String get id => '$file#$name';

  /// `arquivo#Classe`, quando é membro de uma.
  String? get ownerId =>
      name.contains('.') ? '$file#${name.split('.').first}' : null;

  late final Map<String, int> _sequences = _countSequences();

  int get _sequenceCount => tokens.length - _sequenceLength + 1;

  static const int _sequenceLength = 4;

  Map<String, int> _countSequences() {
    final count = <String, int>{};
    for (var i = 0; i < _sequenceCount; i++) {
      final sequence = tokens.getRange(i, i + _sequenceLength).join(' ');
      count[sequence] = (count[sequence] ?? 0) + 1;
    }
    return count;
  }

  double similarityTo(Snippet other) {
    if (_sequenceCount <= 0 || other._sequenceCount <= 0) return 0;
    var common = 0;
    _sequences.forEach((sequence, here) {
      final there = other._sequences[sequence] ?? 0;
      common += here < there ? here : there;
    });
    return 2 * common / (_sequenceCount + other._sequenceCount);
  }
}

/// Dois trechos quase iguais.
final class NearCopy {
  const NearCopy(this.a, this.b, this.similarity);

  final Snippet a;
  final Snippet b;
  final double similarity;

  /// O par em [acceptedNearCopies], igual em qualquer ordem dos dois.
  String get key => _keyOf(a.id, b.id);

  static String _keyOf(String a, String b) =>
      a.compareTo(b) < 0 ? '$a ~ $b' : '$b ~ $a';

  @override
  String toString() =>
      '${similarity.toStringAsFixed(2)}  ${a.file}:${a.line} ${a.name}\n'
      '      ${b.file}:${b.line} ${b.name}\n'
      '      $key';
}

/// Os pares quase iguais do repositório em [root], do mais parecido ao menos.
List<NearCopy> nearCopiesInRepository(String root) => <NearCopy>[
      for (final folder in productFolders)
        ...nearCopies(snippetsInFolder(root, folder)),
    ]..sort((x, y) => y.similarity.compareTo(x.similarity));

/// Os pares quase iguais de [snippets]. Quando duas classes já formam um par,
/// os métodos delas não aparecem de novo.
List<NearCopy> nearCopies(Iterable<Snippet> snippets) {
  final bySize = snippets
      .where((snippet) => snippet.tokens.length >= _fewestTokens)
      .toList()
    ..sort((x, y) => x.tokens.length.compareTo(y.tokens.length));
  final pairs = <NearCopy>[];
  for (var i = 0; i < bySize.length; i++) {
    final a = bySize[i];
    final threshold = _threshold(a.tokens.length);
    // Daqui para cima, nem que `a` esteja inteiro dentro do outro.
    final biggest = a._sequenceCount * (2 - threshold) / threshold;
    for (var j = i + 1; j < bySize.length; j++) {
      final b = bySize[j];
      if (b._sequenceCount > biggest) break;
      // O `build` de um widget é quase o widget inteiro: tipo só com tipo.
      if (a.isType != b.isType) continue;
      final similarity = a.similarityTo(b);
      if (similarity >= threshold) pairs.add(NearCopy(a, b, similarity));
    }
  }
  final copiedTypes = <String>{
    for (final pair in pairs)
      if (pair.a.isType) pair.key,
  };
  return pairs.where((pair) {
    final (ownerA, ownerB) = (pair.a.ownerId, pair.b.ownerId);
    if (ownerA == null || ownerB == null) return true;
    return !copiedTypes.contains(NearCopy._keyOf(ownerA, ownerB));
  }).toList();
}

/// Tudo o que [folder] declara, com caminhos a partir de [root].
Iterable<Snippet> snippetsInFolder(String root, String folder) sync* {
  for (final entry in Directory('$root/$folder').listSync(recursive: true)) {
    final path = entry.path.replaceAll(r'\', '/').substring(root.length + 1);
    if (entry is! File || !path.endsWith('.dart') && !path.endsWith('.ts')) {
      continue;
    }
    // Gerado pelo `flutterfire configure`.
    if (path.endsWith('/firebase_options.dart')) continue;
    yield* snippetsIn(path, entry.readAsStringSync());
  }
}

/// Tudo o que [source] declara, em Dart ou, se [file] termina em `.ts`, em
/// TypeScript.
Iterable<Snippet> snippetsIn(String file, String source) {
  final tokens = _Tokenizer(source, typeScript: file.endsWith('.ts')).read();
  return _declarations(file, tokens, 0, tokens.length, null);
}

/// As declarações entre [from] e [to]. Cada uma vai até o `;` ou até o `}` que
/// fecha o corpo dela.
Iterable<Snippet> _declarations(
  String file,
  List<_Token> tokens,
  int from,
  int to,
  String? owner,
) sync* {
  var start = from;
  var depth = 0;
  var assigned = false;
  int? body;
  for (var i = from; i < to; i++) {
    final text = tokens[i].text;
    if (const <String>{'(', '[', '{'}.contains(text)) {
      if (text == '{' && depth == 0) body ??= i;
      depth++;
    } else if (const <String>{')', ']', '}'}.contains(text)) {
      depth--;
    } else if (depth == 0 && (text == '=' || text == '=>')) {
      assigned = true;
    }
    if (depth > 0) continue;
    // Depois de `=`, o `}` é de um valor; antes de um destes, é de um tipo ou
    // da lista de um `import`.
    final closesBody = text == '}' &&
        !assigned &&
        (i + 1 >= to ||
            !const <String>{';', ')', ',', '.', '>', 'from'}
                .contains(tokens[i + 1].text));
    if (text != ';' && !closesBody) continue;
    yield* _declaration(file, tokens, start, i + 1, body, owner);
    start = i + 1;
    assigned = false;
    body = null;
  }
}

Iterable<Snippet> _declaration(
  String file,
  List<_Token> tokens,
  int from,
  int to,
  int? body,
  String? owner,
) sync* {
  var start = from;
  while (start < to && tokens[start].text == '@') {
    start += 2;
    if (start < to && tokens[start].text == '(') {
      start = _afterGroup(tokens, start);
    }
  }
  if (start >= to) return;
  if (const <String>{'import', 'part', 'library'}
      .contains(tokens[start].text)) {
    return;
  }

  var word = start;
  while (_modifiers.contains(tokens[word].text)) {
    word++;
  }
  final isType = body != null && _typeKeywords.contains(tokens[word].text);
  // `interface class Nome` tem duas.
  while (_typeKeywords.contains(tokens[word].text)) {
    word++;
  }
  final name = isType ? tokens[word].text : _functionName(tokens, start, to);
  if (name == null) return;

  yield Snippet(
    file: file,
    name: owner == null ? name : '$owner.$name',
    line: tokens[start].line,
    isType: isType,
    tokens: <String>[
      for (final token in tokens.getRange(start, to))
        if (!_noise.contains(token.text)) _withoutName(token.text, name),
    ],
  );
  if (isType) yield* _declarations(file, tokens, body + 1, to - 1, name);
}

const Set<String> _modifiers = <String>{
  'export',
  'abstract',
  'final',
  'sealed',
  'base',
};
const Set<String> _typeKeywords = <String>{
  'class',
  'mixin',
  'enum',
  'extension',
  'interface',
  'type',
};

/// Não mudam o que o código faz.
const Set<String> _noise = <String>{
  'const',
  'final',
  'late',
  'readonly',
  'export',
  '@',
  'override',
};

/// O nome da própria declaração não conta, nem ela ser privada.
String _withoutName(String token, String name) {
  if (token == name) return '_';
  return token.length > 1 && token.startsWith('_') ? token.substring(1) : token;
}

/// O último nome antes dos parâmetros, do valor ou do corpo.
String? _functionName(List<_Token> tokens, int from, int to) {
  var generics = 0;
  String? last;
  for (var i = from; i < to; i++) {
    final text = tokens[i].text;
    if (text == '<') generics++;
    if (text == '>') generics--;
    if (generics > 0) continue;
    if (const <String>{'(', '=', '=>', '{', ';', ':'}.contains(text)) {
      if (last != null || text != '(') return last;
      // Devolve um registro: `(String, int) nome()`.
      i = _afterGroup(tokens, i) - 1;
    } else if (tokens[i].isWord && text != 'async') {
      last = text;
    }
  }
  return null;
}

/// O índice depois do `)` que fecha o `(` em [open].
int _afterGroup(List<_Token> tokens, int open) {
  var depth = 0;
  for (var i = open; i < tokens.length; i++) {
    if (tokens[i].text == '(') depth++;
    if (tokens[i].text == ')' && --depth == 0) return i + 1;
  }
  return tokens.length;
}

final class _Token {
  const _Token(this.text, this.line, {this.isWord = false});

  final String text;
  final int line;

  /// Nome ou palavra da linguagem.
  final bool isWord;
}

final class _Tokenizer {
  _Tokenizer(this._source, {required this.typeScript});

  final String _source;
  final bool typeScript;

  final List<_Token> _tokens = <_Token>[];
  int _at = 0;
  int _line = 1;

  static final RegExp _blank = RegExp(r'\s+|//[^\n]*|/\*[\s\S]*?\*/');
  static final RegExp _word = RegExp(r'[A-Za-z_$][\w$]*');
  static final RegExp _number = RegExp(r'\d\w*(?:\.\d\w*)?');
  static final RegExp _regExp =
      RegExp(r'/(?:\\.|\[(?:\\.|[^\]\\\n])*\]|[^/\\\n[])+/\w*');
  static final RegExp _symbol =
      RegExp(r'=>|==|!=|<=|>=|&&|\|\||\?\?|\?\.|\.\.|[\s\S]');

  List<_Token> read() {
    while (_at < _source.length) {
      if (_blank.matchAsPrefix(_source, _at) case final Match blank) {
        _advanceTo(blank.end);
      } else if (_endOfText(_at) case final int end) {
        _add('S', end);
      } else if (_word.matchAsPrefix(_source, _at) case final Match word) {
        _add(word[0]!, word.end, isWord: true);
      } else if (_number.matchAsPrefix(_source, _at) case final Match number) {
        _add('N', number.end);
      } else if (_regExpHere() case final Match regExp) {
        _add('S', regExp.end);
      } else {
        final symbol = _symbol.matchAsPrefix(_source, _at)!;
        _add(symbol[0]!, symbol.end);
      }
    }
    return _tokens;
  }

  void _add(String text, int end, {bool isWord = false}) {
    _tokens.add(_Token(text, _line, isWord: isWord));
    _advanceTo(end);
  }

  void _advanceTo(int end) {
    _line += '\n'.allMatches(_source.substring(_at, end)).length;
    _at = end;
  }

  /// Em TypeScript, uma `/` depois de um valor é divisão; nos outros lugares,
  /// abre uma expressão regular.
  Match? _regExpHere() {
    if (!typeScript || _source[_at] != '/') return null;
    if (_tokens.isNotEmpty) {
      final before = _tokens.last;
      final isValue = before.isWord && before.text != 'return' ||
          const <String>{')', ']', 'N', 'S'}.contains(before.text);
      if (isValue) return null;
    }
    return _regExp.matchAsPrefix(_source, _at);
  }

  /// Onde termina o texto que começa em [start], ou `null` se ali não começa
  /// nenhum. Passa por cima do que houver dentro de `${}`, textos inclusive.
  int? _endOfText(int start) {
    final raw = !typeScript && _source.startsWith(RegExp('r[\'"]'), start);
    final open = raw ? start + 1 : start;
    final quote = _source[open];
    if (quote != "'" && quote != '"' && !(typeScript && quote == '`')) {
      return null;
    }
    final triple = !typeScript && _source.startsWith(quote * 3, open);
    final close = triple ? quote * 3 : quote;
    final interpolates = !raw && (!typeScript || quote == '`');
    var i = open + close.length;
    while (i < _source.length && !_source.startsWith(close, i)) {
      if (!raw && _source[i] == r'\') {
        i += 2;
      } else if (interpolates && _source.startsWith(r'${', i)) {
        i = _endOfInterpolation(i + 2);
      } else {
        i++;
      }
    }
    return i < _source.length ? i + close.length : _source.length;
  }

  int _endOfInterpolation(int start) {
    var depth = 1;
    var i = start;
    while (i < _source.length && depth > 0) {
      if (_endOfText(i) case final int end) {
        i = end;
        continue;
      }
      if (_source[i] == '{') depth++;
      if (_source[i] == '}') depth--;
      i++;
    }
    return i;
  }
}

void main() {
  final found = nearCopiesInRepository(Directory.current.path);
  final fresh =
      found.where((pair) => !acceptedNearCopies.containsKey(pair.key)).toList();
  fresh.forEach(stdout.writeln);
  stdout.writeln(
    '${fresh.length} par(es) novo(s), ${found.length - fresh.length} aceito(s) '
    'em tools/near-copies/accepted.dart.',
  );
  if (fresh.isNotEmpty) exitCode = 1;
}
