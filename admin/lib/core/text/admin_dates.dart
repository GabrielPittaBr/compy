String _two(int value) => value.toString().padLeft(2, '0');

/// "14:20", no horário de quem está olhando.
String adminTimeLabel(DateTime date) {
  final local = date.toLocal();
  return '${_two(local.hour)}:${_two(local.minute)}';
}

/// "03/05/2026 às 14:20", no horário de quem está olhando; [missing] quando
/// não há data.
String adminDateTimeLabel(DateTime? date, {String missing = 'Não informado'}) {
  if (date == null) return missing;
  final local = date.toLocal();
  return '${_two(local.day)}/${_two(local.month)}/${local.year} às '
      '${adminTimeLabel(local)}';
}
