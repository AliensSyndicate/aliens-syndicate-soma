import 'package:flutter/cupertino.dart'
    show CupertinoDatePicker, CupertinoDatePickerMode;
import 'package:flutter/material.dart';

import '../../../app/permissions.dart';
import '../../../design/organisms/card_stack.dart';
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
  bool headerDragOnly = false,
}) => sheet<T>(
  context,
  title: title,
  child: child,
  headerDragOnly: headerDragOnly,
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

class Editor extends StatefulWidget {
  final Store store;
  final Bill initial;
  final Frequency frequency;
  final Occurrence? item;
  final String? sourceId;
  const Editor(
    this.store,
    this.initial, {
    super.key,
    this.item,
    this.sourceId,
    this.frequency = Frequency.monthly,
  });
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  final key = GlobalKey<FormState>();
  late final b = widget.initial;
  late final name = TextEditingController(text: b.name),
      amount = TextEditingController(
        text: widget.item == null && b.amount == 0 ? '' : decimal(b.amount),
      ),
      bank = TextEditingController(text: b.bank),
      parts = TextEditingController(),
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
  late Frequency repeat = widget.frequency == Frequency.custom
      ? Frequency.monthly
      : widget.frequency;
  Frequency get activeFrequency => widget.item?.series.frequency ?? repeat;
  late TimeOfDay time = TimeOfDay(
    hour: ((b.reminder ?? 420) % 1440) ~/ 60,
    minute: (b.reminder ?? 420) % 60,
  );
  bool saving = false;
  late bool settled = widget.item?.done ?? false;

  String _reminderDateText() {
    final target = addDays(date, -advance);
    if (activeFrequency == Frequency.weekdays ||
        activeFrequency == Frequency.weekends ||
        activeFrequency == Frequency.weekly) {
      return S.week[target.weekday % 7];
    }
    return shortDate(target);
  }

  String? partsIssue(String text) =>
      InputRules.installments(text, parseCents(amount.text));
  int? get reminder =>
      notify ? time.hour * 60 + time.minute - advance * 1440 : null;

  // Na edição, o salvar só vale se algum campo ou anexo mudou.
  bool get changed =>
      widget.item == null || edited || settled != widget.item!.done;
  bool get edited =>
      name.text.trim() != b.name ||
      (parseCents(amount.text) ?? 0) != b.amount ||
      bank.text.trim() != b.bank ||
      notes.text.trim() != b.notes ||
      income != b.income ||
      date != b.due ||
      currency != b.currency ||
      category != b.category ||
      method != b.method ||
      card != b.card ||
      account != b.account ||
      reminder != b.reminder ||
      pending.isNotEmpty ||
      removed.isNotEmpty;
  bool get canSave =>
      !saving &&
      changed &&
      name.text.trim().isNotEmpty &&
      InputRules.safeText(name.text) == null &&
      InputRules.safeText(bank.text) == null &&
      (amount.text.trim().isEmpty ||
          InputRules.amount(amount.text, allowZero: true) == null) &&
      validDate &&
      (!split || partsIssue(parts.text.trim()) == null);
  void refresh(String _) => setState(() => error = null);
  bool get split =>
      !income &&
      repeat == Frequency.installment &&
      parts.text.trim().isNotEmpty;
  String? error;
  @override
  void dispose() {
    for (final c in [name, amount, bank, parts, notes]) {
      c.dispose();
    }
    super.dispose();
  }

  // Só concluir ou desconcluir vale para esta ocorrência, sem perguntar o alcance.
  Future<void> _toggleSettled(Occurrence item) async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.store.write(
        (book) => settled
            ? book.pay(item, item.remaining, DateTime.now())
            : book.reopen(item),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) setState(() => error = S.error);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> save() async {
    if (!canSave || !key.currentState!.validate()) return;
    if (widget.item != null && !edited) return _toggleSettled(widget.item!);
    key.currentState!.save();
    final value = parseCents(amount.text) ?? 0;
    final count = split ? int.parse(parts.text.trim()) : 1;
    final cat = category;
    var scope = Scope.current;
    if (widget.item != null) {
      final chosen = await chooseScope(context, widget.item!, false);
      if (chosen == null || !mounted) return;
      scope = chosen;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      if (notify &&
          !(await AppPermissions.ensure(
            context,
            AppPermission.notifications,
          ))) {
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
        reminder: reminder,
      );
      await widget.store.write((book) {
        if (widget.item != null) {
          _apply(book, widget.item!, scope, bill);
        } else {
          book.create(
            bill,
            sourceId: widget.sourceId,
            frequency: repeat,
            parts: count,
            settled: settled,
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

  void _apply(Ledger book, Occurrence item, Scope scope, Bill bill) {
    var target = item;
    // Reabre antes de editar: com pagamento, o valor não pode diminuir.
    if (item.done && !settled) {
      book.reopen(item);
      target = book.occurrence(item.id)!;
    }
    book.change(target, scope, bill);
    if (!item.done && settled) {
      // Em "esta e futuras", a ocorrência passa a ser a primeira da série nova.
      final saved = scope == Scope.future
          ? book.series.last.at(0)!
          : book.occurrence(item.id)!;
      book.pay(saved, saved.remaining, DateTime.now());
    }
  }

  Future<void> remove() async {
    final item = widget.item!;
    final scope = await chooseScope(context, item, true);
    if (scope == null || !mounted) return;
    if (!await confirmMovement(context, S.remove, S.deleteWarning) ||
        !mounted) {
      return;
    }
    final overlay = Overlay.of(context, rootOverlay: true);
    final navigator = Navigator.of(context);
    try {
      final undo = widget.store.removalUndo(item);
      await widget.store.write((book) => book.change(item, scope, null));
      navigator.pop(true);
      showMessage(
        overlay,
        S.deleted,
        status: MessageStatus.success,
        undo: () async {
          try {
            await undo();
          } catch (_) {
            showMessage(overlay, S.restoreFailed, status: MessageStatus.error);
          }
        },
      );
    } catch (_) {
      if (mounted) setState(() => error = S.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: formTheme(context, InkTone.forest),
      child: Builder(
        builder: (context) {
          final footerActions = Column(
            mainAxisSize: MainAxisSize.min,
            spacing: Gap.s,
            children: [
              if (error != null) ErrorLabel(error!),
              SaveButton(
                label: widget.item == null ? S.save : S.edit,
                onPressed: canSave ? save : null,
              ),
              if (widget.item != null)
                boxAction(
                  onPressed: saving ? null : remove,
                  title: S.remove,
                  color: context.forest,
                ),
            ],
          );
          return PageFrame(
            header: CloseHeader(widget.item == null ? S.newEntry : S.editEntry),
            footer: footerActions,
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
    ValueChanged<T> changed, {
    bool pills = false,
    String? searchHint,
  }) {
    return ChoiceField<T>(
      title,
      value,
      options,
      changed,
      pills: pills,
      searchHint: searchHint,
      barrierColor: InkTone.movementScrim,
    );
  }

  Future<void> pickReminder(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final picked = await reminderSheet(context, advance, time);
    if (!context.mounted || picked == null) return;
    if (picked.$1 >= 0) {
      final allowed = await AppPermissions.ensure(
        context,
        AppPermission.notifications,
      );
      if (!mounted || !allowed) return;
    }
    setState(() {
      advance = picked.$1;
      time = picked.$2;
      error = null;
    });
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
  Widget cardList(List<String> names, ValueChanged<String> pick) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Gap.m,
    children: [
      if (card.isNotEmpty && names.contains(''))
        Align(
          alignment: Alignment.centerLeft,
          child: Pill(S.noCard, selected: false, onPressed: () => pick('')),
        ),
      CardStack([
        for (final c in widget.store.book.cards)
          if (names.contains(c['name']))
            stackedCard(
              c,
              currency,
              () => pick(c['name'] as String),
              selected: c['name'] == card,
            ),
      ]),
    ],
  );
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
          validate: (v) => InputRules.amount(v, allowZero: true),
          number: true,
          onChanged: refresh,
        ),
        ChoiceField<String>(
          S.method,
          method,
          methodOptions,
          (v) => setState(() => method = v),
          pills: true,
          barrierColor: InkTone.movementScrim,
        ),
        if (method == creditCardMethod)
          ChoiceField<String>(
            S.cardField,
            card,
            cardOptions,
            (v) => setState(() => card = v),
            emptyText: S.noCard,
            searchHint: S.searchCards,
            onCreate: addCard,
            builder: cardList,
            barrierColor: InkTone.movementScrim,
          ),
        if (accountMethods.contains(method))
          ChoiceField<String>(
            S.accountField,
            account,
            accountOptions,
            (v) => setState(() => account = v),
            emptyText: S.noAccount,
            searchHint: S.searchAccounts,
            onCreate: addAccount,
            pills: true,
            barrierColor: InkTone.movementScrim,
          ),
        if (widget.item == null)
          ChoiceField<Frequency>(
            S.repeat,
            repeat,
            {
              for (final v in Frequency.values)
                if (v != Frequency.custom &&
                    !(income && v == Frequency.installment))
                  v: S.frequencies[v.index],
            },
            (value) => setState(() => repeat = value),
            pills: true,
            isRequired: true,
            barrierColor: InkTone.movementScrim,
          ),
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
          onChanged: (value) => setState(() {
            validDate = value != null;
            if (value != null) date = value;
          }),
          onSaved: (value) => date = value,
        ),
        _ReminderField(
          notify
              ? '${_reminderDateText()} · ${time.format(context)}'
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
          searchHint: S.searchCategories,
          pills: true,
          barrierColor: InkTone.movementScrim,
        ),
        choice(
          S.currency,
          currency,
          currencyOptions,
          (v) => setState(() => currency = v),
          pills: true,
          searchHint: S.searchCurrencies,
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
          color: context.forest,
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: Pill(
            widget.item == null
                ? S.createDone
                : settled
                ? S.done
                : S.conclude,
            selected: settled,
            onPressed: () => setState(() => settled = !settled),
          ),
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
  headerDragOnly: true,
  child: _ReminderOptions(advance, time),
);

class _ReminderOptions extends StatefulWidget {
  final int advance;
  final TimeOfDay time;
  const _ReminderOptions(this.advance, this.time);

  @override
  State<_ReminderOptions> createState() => _ReminderOptionsState();
}

class _ReminderOptionsState extends State<_ReminderOptions>
    with WidgetsBindingObserver {
  PermissionStatus? permission;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    checkPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Na volta das configurações do aparelho.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) checkPermission();
  }

  Future<void> checkPermission() async {
    final status = await AppPermissions.gateway.status(
      AppPermission.notifications,
    );
    if (mounted) setState(() => permission = status);
  }

  Future<void> allow() async {
    if (permission == PermissionStatus.permanentlyDenied) {
      await AppPermissions.gateway.openSettings();
      return;
    }
    final status = await AppPermissions.gateway.request(
      AppPermission.notifications,
    );
    if (mounted) setState(() => permission = status);
  }

  // Ao abrir sem lembrete ativo, inicia pré-selecionado em "No dia".
  late int days = widget.advance < 0 ? 0 : widget.advance;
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

  Widget blocked(BuildContext context) {
    final permanent = permission == PermissionStatus.permanentlyDenied;
    return stack([
      AppText(
        permanent
            ? S.permissionNotificationsBlocked
            : S.permissionNotificationsBody,
        muted: true,
        textAlign: TextAlign.center,
      ),
      SaveButton(label: permanent ? S.openSettings : S.allow, onPressed: allow),
      if (widget.advance >= 0)
        textAction(
          onPressed: () => Navigator.pop(context, (-1, hour)),
          title: S.noReminder,
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (permission == null) return const SizedBox.shrink();
    if (permission != PermissionStatus.granted) return blocked(context);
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
    message(context, S.attachmentMissing, status: MessageStatus.error);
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
            if (deletion || s != Scope.future || o.series.end == null)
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

Future<void> openEntry(BuildContext context, Store store, Occurrence item) =>
    Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => Editor(
          store,
          item.bill,
          item: item,
          frequency: item.series.frequency,
        ),
      ),
    );
