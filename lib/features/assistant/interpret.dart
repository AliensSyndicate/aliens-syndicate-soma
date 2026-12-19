import '../../design/tokens/categories.dart';
import '../../design/tokens/strings.dart';
import '../finance/domain/dates.dart';
import '../finance/domain/ledger.dart';
import '../finance/domain/money.dart';

class Reply {
  final String text;
  final Bill? bill;
  final Frequency frequency;
  const Reply(this.text, {this.bill, this.frequency = Frequency.monthly});
}

DateTime? parseDate(String input, DateTime today) {
  final text = input.toLowerCase();
  if (text.contains('amanhã') || text.contains('amanha')) {
    return addDays(today, 1);
  }
  if (text.contains('hoje')) return day(today);
  if (text.contains('próxima sexta')) {
    return addDays(today, ((5 - today.weekday + 6) % 7) + 1);
  }
  final full = RegExp(r'\b(\d{1,2})/(\d{1,2})/(\d{4})\b').firstMatch(text);
  if (full != null) {
    final d = int.parse(full[1]!),
        m = int.parse(full[2]!),
        y = int.parse(full[3]!);
    final value = DateTime(y, m, d);
    if (y >= 1900 && y <= 2200 && value.day == d && value.month == m) {
      return value;
    }
    return null;
  }
  final due = RegExp(r'\bdia (\d{1,2})\b').firstMatch(text);
  if (due == null) return null;
  final d = int.parse(due[1]!);
  final base = month(
    today,
    text.contains('mês que vem') || text.contains('todo mês') && today.day > d
        ? 1
        : 0,
  );
  final value = DateTime(base.year, base.month, d);
  if (value.day != d || value.isBefore(today)) return null;
  return value;
}

Reply draft(String text, DateTime now) {
  final words = text.split(RegExp('lembre|lembra')).first;
  final date = parseDate(words, now);
  final match = RegExp(r'(?:r\$\s*([\d.,]+)|([\d.,]+)\s*reais)')
      .firstMatch(words);
  if (match == null) return const Reply(S.missing);
  final value = parseCents(match[1] ?? match[2]!);
  if (value == null || value <= 0) return const Reply(S.invalid);
  if (date == null ||
      RegExp(r'amanhã|hoje|\bdia \d+|\d+/\d+/\d+|sexta')
              .allMatches(words)
              .length >
          1) {
    return const Reply(S.ambiguous);
  }
  final name = words
      .substring(0, match.start)
      .replaceFirst(
        RegExp(
          r'^(adicion\w*|cri\w*|registr\w*|lanç\w*|cadastr\w*)\s*(um |uma )?(conta|despesa|receita)?\s*(de )?',
        ),
        '',
      )
      .trim()
      .replaceFirst(RegExp(r'\s+de$'), '')
      .trim();
  if (name.isEmpty) return const Reply(S.missing);
  final frequency = text.contains('todo mês') || text.contains('mensal')
      ? Frequency.monthly
      : text.contains('toda semana')
      ? Frequency.weekly
      : text.contains('todo dia')
      ? Frequency.daily
      : text.contains('anual')
      ? Frequency.yearly
      : text.contains('trimestr')
      ? Frequency.quarterly
      : Frequency.monthly;
  int? reminder;
  if (text.contains('lembr')) {
    final m = RegExp(r'lembr.*dia (\d+) [àa]s (\d+)(?::(\d+))?')
        .firstMatch(text);
    if (m == null) return const Reply(S.missing);
    final days = date.day - int.parse(m[1]!);
    final hour = int.parse(m[2]!), minutes = int.parse(m[3] ?? '0');
    if (days < 0 || days >= date.day || hour > 23 || minutes > 59) {
      return const Reply(S.invalid);
    }
    reminder = hour * 60 + minutes - days * 1440;
  }
  return Reply(
    S.review,
    bill: Bill(
      name,
      value,
      date,
      income: text.contains('receita'),
      reminder: reminder,
    ),
    frequency: frequency,
  );
}

Reply answer(
  String input,
  String intent,
  Ledger book,
  DateTime now,
  String currency,
) {
  final text = input.trim().toLowerCase();
  final today = day(now);
  if (RegExp(r'^(adicion|cri[ae]|registr|lanç|cadastr)').hasMatch(text)) {
    return draft(text, today);
  }
  if (!RegExp(
    'gast|despes|receb|receita|pag|venc|previst|previsão|conta|desembols|entrada|saída',
  ).hasMatch(text)) {
    return const Reply(S.unknown);
  }
  const names = [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];
  final named = names.indexWhere(text.contains) + 1;
  final year = int.tryParse(RegExp(r'\b20\d\d\b').firstMatch(text)?[0] ?? '');
  final date = named > 0
      ? DateTime(
          year ??
              (today.year +
                  (named < today.month && text.contains('previ') ? 1 : 0)),
          named,
        )
      : month(
          today,
          text.contains('mês que vem')
              ? 1
              : text.contains('mês passado')
              ? -1
              : 0,
        );
  final report = Report(book, date, currency);
  String amount(int n) => money(n, currency);
  if (text.contains('venc')) {
    final due = parseDate(text, today);
    if (due == null) return const Reply(S.ambiguous);
    final bills = book
        .range(due, addDays(due, 1), currency: currency)
        .where((o) => !o.bill.income && o.remaining > 0);
    return Reply(
      bills.isEmpty
          ? S.noNext
          : bills
                .map((o) => '${o.bill.name} · ${amount(o.remaining)}')
                .join('\n'),
    );
  }
  if (text.contains('maior')) {
    final items = report.entries.where((o) => !o.bill.income).toList()
      ..sort((a, b) => b.bill.amount.compareTo(a.bill.amount));
    if (items.isEmpty) return const Reply(S.empty);
    return Reply(
      '${items.first.bill.name} · ${amount(items.first.bill.amount)}',
    );
  }
  final kind = text.contains('previ')
      ? 'previsao'
      : RegExp('falta|pendente|a pagar').hasMatch(text)
      ? 'pendente'
      : RegExp('receb|receita').hasMatch(text)
      ? 'recebido'
      : RegExp('gast|paguei|despes').hasMatch(text)
      ? 'gasto'
      : intent;
  final category =
      ([
            for (final g in [...expenseGroups, ...incomeGroups])
              for (final c in g.$2) c.$1,
            ...book.categories.keys,
          ]..sort((a, b) => b.length.compareTo(a.length)))
          .where((name) => text.contains(name.toLowerCase()))
          .firstOrNull;
  if (kind == 'gasto' && category != null) {
    int total = 0;
    for (final s in book.series) {
      for (final e in s.history.entries) {
        final b = s.at(e.key)!.bill;
        if (!b.income && b.category == category && b.currency == currency) {
          for (final p in e.value) {
            if (month(p.date) == date) total += p.amount;
          }
        }
      }
    }
    return Reply('$category · ${amount(total)}');
  }
  if (kind == 'gasto' &&
      RegExp(r'gastei (em|com) ').hasMatch(text) &&
      named == 0) {
    return const Reply(S.unknown);
  }
  return switch (kind) {
    'gasto' => Reply('${S.paid} · ${amount(report.paid)}'),
    'recebido' => Reply('${S.received} · ${amount(report.received)}'),
    'pendente' => Reply('${S.pending} · ${amount(report.openExpense)}'),
    'previsao' => Reply('${S.projected} · ${amount(report.projected)}'),
    _ => const Reply(S.unknown),
  };
}
