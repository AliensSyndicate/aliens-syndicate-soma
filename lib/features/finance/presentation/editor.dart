import 'package:flutter/cupertino.dart'
    show CupertinoDatePicker, CupertinoDatePickerMode;
import 'package:flutter/material.dart';

import '../../../design/ui.dart';

import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';

import '../data/attachments.dart';
import 'registry.dart';
import '../data/store.dart';
import '../domain/dates.dart';
import '../domain/ledger.dart';
import '../domain/money.dart';
import 'validation.dart';

Future<T?> movementSheet<T>(
  BuildContext context, {
  required String title,
  required Widget child,
  SheetSize size = SheetSize.fit,
}) => sheet<T>(
  context,
  title: title,
  child: child,
  size: size,
  barrierColor: InkTone.movementScrim,
);

Future<bool> confirmMovement(
  BuildContext context,
  String title,
  String prompt,
) async =>
    await movementSheet<bool>(
      context,
      title: title,
      child: stack([
        AppText(prompt),
        primary(S.confirm, () => Navigator.pop(context, true)),
        textAction(
          onPressed: () => Navigator.pop(context, false),
          title: S.cancel,
        ),
      ]),
    ) ??
    false;

const customUnits = [
  Frequency.daily,
  Frequency.weekly,
  Frequency.monthly,
  Frequency.yearly,
];

String unitName(Frequency f) => switch (f) {
  Frequency.daily => S.unitDay,
  Frequency.weekly => S.unitWeek,
  Frequency.monthly => S.unitMonth,
  _ => S.unitYear,
};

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
    this.frequency = Frequency.monthly,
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
      parts = TextEditingController(),
      everyText = TextEditingController(text: '1'),
      notes = TextEditingController(text: b.notes);
  late List<Attachment> attachments = [...b.attachments];
  final List<Attachment> removed = [];
  final List<PlatformFile> pending = [];
  late bool income = b.income;
  late int advance = b.reminder == null ? -1 : -(b.reminder! / 1440).floor();
  bool get notify => advance >= 0;
  bool validDate = true;
  late DateTime date = b.due;
  late String currency = b.currency,
      category = b.category,
      method = b.method,
      card = b.card,
      account = b.account;
  late Frequency repeat = widget.frequency;
  Frequency unit = Frequency.monthly;
  late TimeOfDay time = TimeOfDay(
    hour: ((b.reminder ?? 540) % 1440) ~/ 60,
    minute: (b.reminder ?? 540) % 60,
  );
  bool saving = false;
  String? everyIssue(String text) {
    final n = int.tryParse(text.trim());
    return n != null && n >= 1 && n <= 999 ? null : S.integerRange(1, 999);
  }

  String? partsIssue(String text) =>
      InputRules.installments(text, parseCents(amount.text));
  bool get canSave =>
      !saving &&
      name.text.trim().isNotEmpty &&
      InputRules.safeText(name.text) == null &&
      InputRules.safeText(bank.text) == null &&
      InputRules.amount(amount.text) == null &&
      validDate &&
      (!split || partsIssue(parts.text.trim()) == null) &&
      (repeat != Frequency.custom || everyIssue(everyText.text) == null);
  void refresh(String _) => setState(() => error = null);
  bool get split =>
      !income &&
      repeat == Frequency.installment &&
      parts.text.trim().isNotEmpty;
  String? error;
  @override
  void dispose() {
    for (final c in [name, amount, bank, parts, everyText, notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (!canSave || !key.currentState!.validate()) return;
    key.currentState!.save();
    final value = parseCents(amount.text)!;
    final count = split ? int.parse(parts.text.trim()) : 1;
    final every = repeat == Frequency.custom
        ? int.parse(everyText.text.trim())
        : 1;
    final cat = category;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      if (notify && !(await widget.store.reminders?.request() ?? false)) {
        if (mounted) setState(() => error = S.denied);
        return;
      }
      final stored = [
        for (final file in pending)
          if (file.path != null) await storeAttachment(file.path!, file.name),
      ];
      final bill = Bill(
        name.text.trim(),
        value,
        date,
        currency: currency,
        income: income,
        category: cat,
        method: method,
        card: method == creditCardMethod ? card : '',
        account: accountMethods.contains(method) ? account : '',
        bank: bank.text.trim(),
        description: b.description,
        notes: notes.text.trim(),
        attachments: [...attachments, ...stored],
        reminder: notify ? time.hour * 60 + time.minute - advance * 1440 : null,
      );
      await widget.store.write((book) {
        if (widget.item != null) {
          book.change(widget.item!, widget.scope, bill);
        } else {
          book.create(
            bill,
            frequency: repeat,
            every: every,
            unit: unit,
            parts: count,
          );
        }
      });
      for (final attachment in removed) {
        await deleteAttachment(attachment);
      }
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
    return Theme(
      data: formTheme(context, InkTone.blue),
      child: Builder(
        builder: (context) {
          final action = Column(
            mainAxisSize: MainAxisSize.min,
            spacing: Gap.s,
            children: [
              if (error != null) ErrorLabel(error!),
              SaveButton(onPressed: canSave ? save : null),
            ],
          );
          return PageFrame(
            header: TitleHeader(widget.item == null ? S.newEntry : S.edit),
            footer: action,
            child: _form(context),
          );
        },
      ),
    );
  }

  Widget choice<T extends Object>(
    String title,
    T value,
    Map<T, String> options,
    ValueChanged<T> changed,
  ) {
    return ChoiceField<T>(
      title,
      value,
      options,
      changed,
      barrierColor: InkTone.movementScrim,
    );
  }

  Future<void> pickReminder(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final picked = await reminderSheet(context, advance, time);
    if (mounted && picked != null) {
      setState(() {
        advance = picked.$1;
        time = picked.$2;
        error = null;
      });
    }
  }

  Future<void> addAttachments() async {
    final files = await pickAttachments();
    if (mounted && files.isNotEmpty) setState(() => pending.addAll(files));
  }

  void changeType(int index) => setState(() {
    income = index == 1;
    category = '';
    if (income && repeat == Frequency.installment) repeat = Frequency.monthly;
  });

  Map<String, String> get methodOptions => {
    '': S.noMethod,
    for (final m in paymentMethods) m: m,
  };
  Future<void> addCard() async {
    final name = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => NewCardPage(widget.store, currency)),
    );
    if (name != null && mounted) setState(() => card = name);
  }

  Future<void> addAccount() async {
    final name = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => NewAccountPage(widget.store)),
    );
    if (name != null && mounted) setState(() => account = name);
  }

  Map<String, String> get cardOptions => {
    '': S.noCard,
    for (final c in widget.store.book.cards)
      c['name'] as String: c['name'] as String,
  };
  Map<String, String> get accountOptions => {
    '': S.noAccount,
    for (final a in widget.store.book.accounts)
      a['name'] as String: a['name'] as String,
  };

  List<CategoryGroup> get categoryGroups =>
      income ? incomeGroups : expenseGroups;
  Map<String, String> get categoryOptions => {
    '': S.none,
    for (final g in categoryGroups)
      for (final c in g.$2) c.$1: c.$1,
    for (final name in widget.store.book.categories.keys) name: name,
  };
  Map<String, Glyph> get categoryIcons => {
    for (final g in categoryGroups)
      for (final c in g.$2) c.$1: c.$2,
    for (final e in widget.store.book.categories.entries)
      e.key: Symbols.categories[e.value],
  };
  Map<String, List<String>> get categorySections => {
    '': [
      '',
      for (final g in categoryGroups)
        if (g.$1.isEmpty)
          for (final c in g.$2) c.$1,
    ],
    for (final g in categoryGroups)
      if (g.$1.isNotEmpty) g.$1: [for (final c in g.$2) c.$1],
    if (widget.store.book.categories.isNotEmpty)
      S.yourCategories: [...widget.store.book.categories.keys],
  };

  Widget _form(BuildContext context) {
    return Form(
      key: key,
      child: stack([
        Theme(
          data: formTheme(context, income ? context.success : context.error),
          child: choice(S.type, income ? 1 : 0, {
            0: S.expense,
            1: S.income,
          }, changeType),
        ),
        field(
          S.name,
          name,
          validate: InputRules.safeText,
          required: true,
          onChanged: refresh,
        ),
        field(
          S.amount,
          amount,
          currency: currency,
          validate: InputRules.amount,
          number: true,
          required: true,
          onChanged: refresh,
        ),
        ChoiceField<String>(
          S.method,
          method,
          methodOptions,
          (v) => setState(() => method = v),
          barrierColor: InkTone.movementScrim,
        ),
        if (method == creditCardMethod)
          ChoiceField<String>(
            S.cardField,
            card,
            cardOptions,
            (v) => setState(() => card = v),
            createLabel: S.newCard,
            onCreate: addCard,
            barrierColor: InkTone.movementScrim,
          ),
        if (accountMethods.contains(method))
          ChoiceField<String>(
            S.accountField,
            account,
            accountOptions,
            (v) => setState(() => account = v),
            createLabel: S.newAccount,
            onCreate: addAccount,
            barrierColor: InkTone.movementScrim,
          ),
        if (widget.item == null)
          ChoiceField<Frequency>(
            S.repeat,
            repeat,
            {
              for (final v in Frequency.values)
                if (!(income && v == Frequency.installment))
                  v: S.frequencies[v.index],
            },
            (value) => setState(() => repeat = value),
            isRequired: true,
            barrierColor: InkTone.movementScrim,
          ),
        if (widget.item == null && repeat == Frequency.custom) ...[
          field(
            S.repeatEvery,
            everyText,
            integer: true,
            validate: everyIssue,
            onChanged: refresh,
          ),
          ChoiceField<Frequency>(
            S.repeatUnit,
            unit,
            {for (final u in customUnits) u: unitName(u)},
            (value) => setState(() => unit = value),
            barrierColor: InkTone.movementScrim,
          ),
        ],
        if (widget.item == null) ...[
          if (!income && repeat == Frequency.installment)
            field(
              S.parts,
              parts,
              integer: true,
              validate: partsIssue,
              hint: S.partsHint,
              onChanged: refresh,
            ),
        ],
        DateField(
          income ? S.entryDate : S.date,
          initial: date,
          onChanged: (value) => setState(() => validDate = value != null),
          onSaved: (value) => date = value,
        ),
        _ReminderField(
          notify
              ? '${shortDate(addDays(date, -advance))} · ${time.format(context)}'
              : S.noReminder,
          () => pickReminder(context),
        ),
        if (notify) label(context, S.reminderHint),
        ChoiceField<String>(
          S.category,
          category,
          categoryOptions,
          (v) => setState(() => category = v),
          icons: categoryIcons,
          iconInField: false,
          sections: categorySections,
          barrierColor: InkTone.movementScrim,
        ),
        choice(
          S.currency,
          currency,
          currencyOptions,
          (v) => setState(() => currency = v),
        ),
        field(S.bank, bank, validate: InputRules.safeText, onChanged: refresh),
        field(
          S.notes,
          notes,
          validate: InputRules.safeText,
          onChanged: refresh,
          maxLines: 6,
        ),
        heading(S.attachments),
        for (final a in attachments)
          itemTile(
            flush: true,
            title: AppText(a.name),
            trailing: textAction(
              onPressed: () => setState(() {
                attachments.remove(a);
                removed.add(a);
              }),
              title: S.remove,
              destructive: true,
            ),
          ),
        for (final f in pending)
          itemTile(
            flush: true,
            title: AppText(f.name),
            trailing: textAction(
              onPressed: () => setState(() => pending.remove(f)),
              title: S.remove,
              destructive: true,
            ),
          ),
        boxAction(
          onPressed: addAttachments,
          title: S.addAttachment,
          color: InkTone.blue,
        ),
      ]),
    );
  }
}

Future<(int, TimeOfDay)?> reminderSheet(
  BuildContext context,
  int advance,
  TimeOfDay time,
) => movementSheet<(int, TimeOfDay)>(
  context,
  title: S.reminder,
  size: SheetSize.full,
  child: _ReminderOptions(advance, time),
);

class _ReminderOptions extends StatefulWidget {
  final int advance;
  final TimeOfDay time;
  const _ReminderOptions(this.advance, this.time);

  @override
  State<_ReminderOptions> createState() => _ReminderOptionsState();
}

class _ReminderOptionsState extends State<_ReminderOptions> {
  late int days = widget.advance;
  late TimeOfDay hour = widget.time;

  /// -1 = sem lembrete; demais valores são dias de antecedência.
  List<int> get options {
    const standard = [30, 7, 1, 0];
    return [-1, ...standard, if (days > 1 && !standard.contains(days)) days]
      ..sort((a, b) => b.compareTo(a));
  }

  String label(int value) => switch (value) {
    -1 => S.noReminder,
    0 => S.sameDay,
    1 => S.previousDay,
    7 => S.oneWeekBefore,
    30 => S.thirtyDaysBefore,
    _ => '$value ${S.daysBefore}',
  };

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (c) => stack([
        heading(S.reminderDate),
        Wrap(
          spacing: Gap.s,
          runSpacing: Gap.s,
          children: [
            for (final value in options)
              Pill(
                label(value),
                selected: value == days,
                onPressed: () => setState(() => days = value),
              ),
          ],
        ),
        heading(S.time),
        SizedBox(
          height: Dim.timePicker,
          child: CupertinoDatePicker(
            mode: CupertinoDatePickerMode.time,
            use24hFormat: true,
            initialDateTime: DateTime(
              2000,
              1,
              1,
              widget.time.hour,
              widget.time.minute,
            ),
            onDateTimeChanged: (value) => hour = TimeOfDay.fromDateTime(value),
          ),
        ),
        primary(S.confirm, () => Navigator.pop(c, (days, hour))),
      ]),
    );
  }
}

class _ReminderField extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const _ReminderField(this.text, this.onTap);

  @override
  Widget build(BuildContext context) => InkWell(
    enableFeedback: false,
    borderRadius: Corners.field,
    onTap: onTap,
    child: LabeledInput(
      S.reminder,
      child: InputDecorator(
        decoration: const InputDecoration(
          suffixIcon: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: InputArrow(),
          ),
        ),
        child: Text(text, style: Type.input),
      ),
    ),
  );
}

Future<void> openAttachment(BuildContext context, Attachment attachment) async {
  final file = await attachmentFile(attachment);
  if (!context.mounted) return;
  if (file == null) {
    showMessage(ScaffoldMessenger.of(context), S.attachmentMissing);
    return;
  }
  await OpenFilex.open(file.path);
}

Future<Scope?> chooseScope(
  BuildContext context,
  Occurrence o,
  bool deletion,
) async {
  if (o.series.frequency == Frequency.once) return Scope.current;
  return movementSheet<Scope>(
    context,
    title: S.changeScope,
    child: stack([
      AppText(deletion ? S.scopeDelete : S.scopeEdit),
      Wrap(
        spacing: Gap.s,
        runSpacing: Gap.s,
        children: [
          for (final s in Scope.values)
            if (deletion ||
                s == Scope.current ||
                s == Scope.future && o.series.end == null)
              Pill(
                S.scope[s.index],
                selected: false,
                onPressed: () => Navigator.pop(context, s),
              ),
        ],
      ),
    ]),
  );
}

// Linha de detalhe: rótulo em destaque à esquerda e valor à direita.
Widget _detailRow(String label, String value, {Color? color}) => Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  spacing: Gap.m,
  children: [
    Text(label, style: Type.lead),
    Expanded(
      child: Text(
        value,
        textAlign: TextAlign.right,
        style: Type.body.merge(Type.digits).copyWith(color: color),
      ),
    ),
  ],
);

Widget _detailSection(BuildContext context, String title) =>
    Text(title, style: Type.small.copyWith(color: context.secondary));

/// Detalhes do lançamento. Em [registry] (aba Todos) mostra o cadastro, sem
/// data, restante nem histórico, e só oferece editar e excluir.
Future<void> details(
  BuildContext context,
  Store store,
  Occurrence item, {
  bool registry = false,
}) async {
  final b = registry ? item.series.base : item.bill;
  final done = item.remaining == 0;
  final result = await movementSheet<String>(
    context,
    title: b.name,
    child: Theme(
      data: formTheme(context, InkTone.blue),
      child: Builder(
        builder: (sheet) => stack([
          _detailRow(
            b.income ? S.income : S.expense,
            money(b.amount, b.currency),
            color: b.income ? context.success : context.error,
          ),
          if (!registry)
            _detailRow(b.income ? S.entryDate : S.date, shortDate(b.due)),
          if (b.category.isNotEmpty) _detailRow(S.category, b.category),
          if (b.method.isNotEmpty) _detailRow(S.method, b.method),
          if (b.card.isNotEmpty) _detailRow(S.cardField, b.card),
          if (b.account.isNotEmpty) _detailRow(S.accountField, b.account),
          if (b.bank.isNotEmpty) _detailRow(S.bank, b.bank),
          if (item.series.frequency != Frequency.once)
            _detailRow(
              S.repeat,
              item.series.frequency == Frequency.custom
                  ? '${S.repeatEvery} ${item.series.every} ${unitName(item.series.unit)}'
                  : S.frequencies[item.series.frequency.index],
            ),
          if (!registry)
            _detailRow(S.remaining, money(item.remaining, b.currency)),
          if (b.notes.isNotEmpty) _detailRow(S.notes, b.notes),
          if (!registry && item.payments.isNotEmpty) ...[
            const Divider(),
            _detailSection(context, S.history),
            for (final p in item.payments)
              _detailRow(shortDate(p.date), money(p.amount, b.currency)),
          ],
          if (b.attachments.isNotEmpty) ...[
            const Divider(),
            _detailSection(context, S.attachments),
            for (final a in b.attachments)
              itemTile(
                flush: true,
                title: AppText(a.name),
                onTap: () => openAttachment(context, a),
              ),
          ],
          SaveButton(
            label: registry
                ? S.edit
                : done
                ? S.undo
                : S.conclude,
            onPressed: () => Navigator.pop(
              sheet,
              registry
                  ? 'edit'
                  : done
                  ? 'undo'
                  : 'complete',
            ),
          ),
          if (!registry)
            boxAction(
              onPressed: () => Navigator.pop(sheet, 'edit'),
              title: S.edit,
              color: InkTone.blue,
            ),
          boxAction(
            onPressed: () => Navigator.pop(sheet, 'delete'),
            title: S.remove,
            color: InkTone.blue,
          ),
        ]),
      ),
    ),
  );
  if (result == null || !context.mounted) return;
  if (result == 'undo' || result == 'complete') {
    try {
      await store.write(
        (book) => result == 'undo'
            ? book.reopen(item)
            : book.pay(item, item.remaining, DateTime.now()),
      );
    } catch (_) {
      if (context.mounted) message(context, S.error);
    }
    return;
  }
  final scope = await chooseScope(context, item, result == 'delete');
  if (scope == null || !context.mounted) return;
  if (result == 'edit') {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => Editor(store, item.bill, item: item, scope: scope),
      ),
    );
    return;
  }
  if (!await confirmMovement(context, S.remove, S.deleteWarning) ||
      !context.mounted) {
    return;
  }
  try {
    final undo = store.removalUndo(item);
    await store.write((book) => book.change(item, scope, null));
    if (!context.mounted) return;
    showMessage(
      ScaffoldMessenger.of(context),
      S.deleted,
      undo: () async {
        try {
          await undo();
        } catch (_) {
          if (context.mounted) message(context, S.restoreFailed);
        }
      },
    );
  } catch (_) {
    if (context.mounted) message(context, S.error);
  }
}
