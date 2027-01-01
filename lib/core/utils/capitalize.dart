/// Primeira letra maiúscula, o resto como veio: "sábado" → "Sábado".
String capitalize(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
