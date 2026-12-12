import 'package:flutter/material.dart';

import '../../../design/ui.dart';
import '../../calendar/calendar.dart';
import '../data/store.dart';
import '../domain/dates.dart';
import '../domain/ledger.dart';
import '../domain/money.dart';

class Editor extends StatefulWidget {
  final Store store;
  final Bill initial;
  final Frequency frequency;
  final Occurrence? item;
  final Scope scope;
  const Editor(
    this.store,
    this.initial, {
    super.key,
    this.item,
    this.frequency = Frequency.once,
    this.scope = Scope.current,
  });
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  final key = GlobalKey<FormState>();
  late final b = widget.initial;
  late final name = TextEditingController(text: b.name),
      amount = TextEditingController(
        text: b.amount == 0 ? '' : decimal(b.amount),
      ),
      bank = TextEditingController(text: b.bank),
      parts = TextEditingController(text: '2'),
      custom = TextEditingController(),
      days = TextEditingController(
        text: '${-((b.reminder ?? 0) / 1440).floor()}',
      );
  late bool income = b.income, notify = b.reminder != null;
  late DateTime date = b.due;
  late String currency = b.currency, method = b.method, category = b.category;
  late Frequency repeat = widget.frequency;
  late TimeOfDay time = TimeOfDay(
    hour: ((b.reminder ?? 540) % 1440) ~/ 60,
    minute: (b.reminder ?? 540) % 60,
  );
  int icon = 0;
  bool split = false, paid = false, saving = false;
  String? error;
  @override
  void dispose() {
    for (final c in [name, amount, bank, parts, custom, days]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !key.currentState!.validate()) return;
    final value = parseCents(amount.text) ?? 0;
    final count = split ? int.tryParse(parts.text) ?? 0 : 1;
    final advance = notify ? int.tryParse(days.text) ?? -1 : 0;
    final cat = category == S.customCategory ? custom.text.trim() : category;
    if (value <= 0 ||
        advance < 0 ||
        advance > 30 ||
        split && (count < 2 || count > 120 || value < count) ||
        category == S.customCategory &&
            (cat.isEmpty || cat == S.customCategory) ||
        RegExp(r'(?:\d[ -]?){13,19}').hasMatch('${name.text} ${bank.text}')) {
      setState(() => error = S.invalid);
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      if (notify && !(await widget.store.reminders?.request() ?? false)) {
        if (mounted) setState(() => error = S.denied);
        return;
      }
      final bill = Bill(
        name.text.trim(),
        value,
        date,
        currency: currency,
        income: income,
        category: cat,
        method: method,
        bank: bank.text.trim(),
        reminder: notify ? time.hour * 60 + time.minute - advance * 1440 : null,
      );
      await widget.store.write((book) {
        if (category == S.customCategory) {
          book.categories.putIfAbsent(cat, () => icon);
        }
        if (widget.item != null) {
          book.change(widget.item!, widget.scope, bill);
        } else {
          book.create(bill, frequency: repeat, parts: count, settled: paid);
        }
      });
      if (mounted) Navigator.pop(context, true);
    } on ArgumentError {
      if (mounted) setState(() => error = S.conflict);
    } catch (_) {
      if (mounted) setState(() => error = S.error);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final creating = widget.item == null;
    return Form(
      key: key,
      child: stack(creating ? S.newEntry : S.edit, [
        picker(
          [S.expense, S.income],
          income ? 1 : 0,
          (i) => setState(() {
            income = i == 1;
            if (income) split = false;
          }),
        ),
        field(S.name, name, required: true),
        field(S.amount, amount, number: true, required: true),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Mark(Symbols.calendar),
          title: Text(income ? S.entryDate : S.date),
          trailing: Text(shortDate(date), style: Type.lead),
          onTap: () async {
            final picked = await pickDate(context, date);
            if (picked != null) setState(() => date = picked);
          },
        ),
        if (creating) ...[
          if (!split)
            select(S.repeat, repeat, {
              for (final v in Frequency.values) v: S.frequencies[v.index],
            }, (v) => setState(() => repeat = v)),
          if (!income && repeat == Frequency.once)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(S.installments),
              value: split,
              onChanged: (v) => setState(() {
                split = v;
                paid = false;
              }),
            ),
          if (split) field(S.parts, parts, integer: true, required: true),
          if (!split)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(income ? S.collected : S.settled),
              value: paid,
              onChanged: (v) => setState(() => paid = v),
            ),
        ],
        select(S.category, category, {
          '': S.none,
          ...choices([
            ...S.categories,
            ...widget.store.book.categories.keys,
            S.customCategory,
          ]),
        }, (v) => setState(() => category = v)),
        if (category == S.customCategory) ...[
          field(S.customCategory, custom, required: true),
          Wrap(
            children: [
              for (final e in Symbols.categories.indexed)
                IconButton(
                  isSelected: e.$1 == icon,
                  style: IconButton.styleFrom(
                    backgroundColor: e.$1 == icon ? InkTone.lime : null,
                  ),
                  onPressed: () => setState(() => icon = e.$1),
                  tooltip: '${S.icon} ${e.$1 + 1}',
                  icon: Mark(e.$2, color: e.$1 == icon ? InkTone.black : null),
                ),
            ],
          ),
        ],
        ExpansionTile(
          title: const Text(S.optional),
          tilePadding: EdgeInsets.zero,
          initiallyExpanded:
              notify ||
              currency != 'BRL' ||
              method != '' ||
              bank.text.isNotEmpty,
          children: [
            Column(
              spacing: Gap.m,
              children: [
                select(
                  S.currency,
                  currency,
                  choices(currencies),
                  (v) => setState(() => currency = v),
                ),
                field(S.bank, bank),
                select(S.method, method, {
                  '': S.methods.first,
                  ...choices(S.methods.skip(1)),
                }, (v) => setState(() => method = v)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(S.reminder),
                  value: notify,
                  onChanged: (v) => setState(() => notify = v),
                ),
                if (notify) ...[
                  label(context, S.reminderHint),
                  field(S.daysBefore, days, integer: true),
                  ListTile(
                    title: const Text(S.time),
                    trailing: Text(time.format(context)),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: time,
                      );
                      if (picked != null) setState(() => time = picked);
                    },
                  ),
                ],
              ],
            ),
          ],
        ),
        if (error != null) Text(error!, style: TextStyle(color: context.error)),
        primary(S.save, saving ? null : save, glyph: Symbols.check),
      ]),
    );
  }
}

Future<Scope?> chooseScope(
  BuildContext context,
  Occurrence o,
  bool deletion,
) async {
  if (o.series.frequency == Frequency.once) return Scope.current;
  return sheet<Scope>(
    context,
    stack(S.changeScope, [
      for (final s in Scope.values)
        if (deletion ||
            s == Scope.current ||
            s == Scope.future && o.series.end == null)
          ListTile(
            title: Text(S.scope[s.index]),
            onTap: () => Navigator.pop(context, s),
          ),
    ]),
  );
}

Future<void> details(BuildContext context, Store store, Occurrence item) async {
  final b = item.bill;
  final result = await sheet<String>(
    context,
    stack(b.name, [
      pair(b.income ? S.income : S.expense, money(b.amount, b.currency)),
      pair(b.income ? S.entryDate : S.date, shortDate(b.due)),
      if (b.category.isNotEmpty) pair(S.category, b.category),
      if (b.method.isNotEmpty) pair(S.method, b.method),
      if (b.bank.isNotEmpty) pair(S.bank, b.bank),
      if (item.series.frequency != Frequency.once)
        pair(S.repeat, S.frequencies[item.series.frequency.index]),
      if (item.payments.isNotEmpty) ...[
        heading(S.history),
        for (final p in item.payments)
          pair(shortDate(p.date), money(p.amount, b.currency)),
      ],
      pair(S.remaining, money(item.remaining, b.currency)),
      if (item.remaining > 0)
        primary(
          b.income ? S.collect : S.partial,
          () => Navigator.pop(context, 'pay'),
        ),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'edit'),
            child: const Text(S.edit),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'delete'),
            child: Text(S.remove, style: TextStyle(color: context.error)),
          ),
        ],
      ),
    ]),
  );
  if (result == null || !context.mounted) return;
  if (result == 'pay') {
    final input = TextEditingController(text: decimal(item.remaining));
    var date = day(DateTime.now());
    String? error;
    bool saving = false;
    await sheet<void>(
      context,
      StatefulBuilder(
        builder: (c, update) => stack(b.income ? S.collect : S.partial, [
          pair(S.remaining, money(item.remaining, b.currency)),
          field(S.amount, input, number: true),
          ListTile(
            title: Text(b.income ? S.collectionDate : S.paymentDate),
            subtitle: Text(shortDate(date)),
            onTap: () async {
              final value = await pickDate(c, date, last: DateTime.now());
              if (value != null) update(() => date = value);
            },
          ),
          if (error != null) Text(error!, style: TextStyle(color: c.error)),
          primary(
            S.confirm,
            saving
                ? null
                : () async {
                    final amount = parseCents(input.text) ?? 0;
                    if (amount <= 0 || amount > item.remaining) {
                      update(() => error = S.invalid);
                      return;
                    }
                    update(() => saving = true);
                    try {
                      await store.write((book) => book.pay(item, amount, date));
                      if (c.mounted) Navigator.pop(c);
                    } catch (_) {
                      if (c.mounted) {
                        update(() {
                          error = S.error;
                          saving = false;
                        });
                      }
                    }
                  },
          ),
        ]),
      ),
    );
    return;
  }
  final scope = await chooseScope(context, item, result == 'delete');
  if (scope == null || !context.mounted) return;
  if (result == 'edit') {
    await sheet(context, Editor(store, b, item: item, scope: scope));
    return;
  }
  if (!await confirm(context, S.deleteWarning) || !context.mounted) return;
  try {
    final undo = store.removalUndo(item);
    await store.write((book) => book.change(item, scope, null));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text(S.deleted),
          duration: Motion.undo,
          action: SnackBarAction(
            label: S.undo,
            onPressed: () async {
              try {
                await undo();
              } catch (_) {
                if (context.mounted) message(context, S.restoreFailed);
              }
            },
          ),
        ),
      );
  } catch (_) {
    if (context.mounted) message(context, S.error);
  }
}
