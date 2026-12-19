import 'dart:convert';

import '../domain/ledger.dart';

/// Chave do registro de configurações (categorias, cartões e contas).
const settingsKey = 'settings';

/// Divide o livro em registros: uma atividade (série) por ID, mais as configurações.
Map<String, String> splitLedger(Ledger book) => {
  for (final s in book.series) s.id: jsonEncode(s),
  settingsKey: jsonEncode({
    'categories': book.categories,
    'cards': book.cards,
    'accounts': book.accounts,
  }),
};

/// Remonta o livro a partir dos registros de [splitLedger].
Ledger joinLedger(Map<String, String> parts) {
  final settings = parts[settingsKey] == null
      ? const <String, dynamic>{}
      : jsonDecode(parts[settingsKey]!) as Json;
  return Ledger(
    series: [
      for (final e in parts.entries)
        if (e.key != settingsKey) Series.read(jsonDecode(e.value) as Json),
    ],
    categories: Map<String, int>.from(settings['categories'] ?? const {}),
    cards: List<Json>.from(settings['cards'] ?? const []),
    accounts: List<Json>.from(settings['accounts'] ?? const []),
  );
}
