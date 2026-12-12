import 'package:flutter/material.dart';

import '../design/ui.dart';
import '../design/organisms/entries.dart';
import '../features/calendar/calendar.dart';
import '../features/finance/data/store.dart';
import '../features/finance/domain/ledger.dart';
import '../features/finance/domain/money.dart';
import '../features/finance/domain/dates.dart';
import '../features/finance/presentation/editor.dart';
import '../features/finance/presentation/management.dart';
import '../features/home/home.dart';
import '../features/shopping/cart.dart';
import '../features/shopping/page.dart';
import '../features/calculators/page.dart';
import '../features/auth/account.dart';
import '../features/settings/settings.dart';
import '../features/assistant/assistant.dart';

class Shell extends StatefulWidget {
  final Store store;
  final Account? account;
  final Sync? sync;
  final ThemeMode theme;
  final ValueChanged<ThemeMode> changeTheme;
  const Shell(
    this.store,
    this.account,
    this.sync,
    this.theme,
    this.changeTheme, {
    super.key,
  });
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int tab = 0, mode = 2;
  DateTime date = day(DateTime.now());
  final cart = Cart();
  Store get store => widget.store;
  late String currency = store.box.get('currency') ?? 'BRL';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    store.reminders?.action.addListener(notification);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) notification();
    });
  }

  @override
  void dispose() {
    store.reminders?.action.removeListener(notification);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.sync?.run();
      store.schedule();
      setState(() {});
    }
  }

  Future<void> notification() async {
    final response = store.reminders?.action.value;
    if (response == null) return;
    store.reminders?.action.value = null;
    final parts = response.payload?.split('/');
    if (parts == null || parts.length != 2) return;
    final series = store.book.series
        .where((s) => s.id == parts.first)
        .firstOrNull;
    final item = series?.at(int.tryParse(parts.last) ?? -1);
    if (item == null || item.remaining <= 0) return;
    try {
      if (response.actionId == 'later') {
        await store.postpone(item);
        if (mounted && !store.scheduleError) message(context, S.snoozed);
      } else if (response.actionId == 'settle') {
        final amount = money(item.remaining, item.bill.currency);
        if (await confirm(
              context,
              '${item.bill.name} · $amount\n${S.settleQuestion}',
            ) &&
            mounted) {
          await store.write((l) => l.pay(item, item.remaining, DateTime.now()));
        }
      } else {
        open(item);
      }
    } catch (_) {
      if (mounted) message(context, S.error);
    }
  }

  Future<bool> edit(Bill b, [Frequency frequency = Frequency.once]) async =>
      await sheet<bool>(context, Editor(store, b, frequency: frequency)) ??
      false;
  void add() => edit(Bill('', 0, date, currency: currency));
  void choose(DateTime d) => setState(() => date = d);
  void open(Occurrence o) => details(context, store, o);
  Widget page() {
    final book = store.book;
    final start = mode == 1 ? weekStart(date) : date;
    return switch (tab) {
      0 => Home(book, date, currency, open, choose, add),
      1 => Column(
        spacing: Gap.m,
        children: [
          Calendar(
            book,
            date,
            choose,
            mode: mode,
            onMode: (v) => setState(() => mode = v),
          ),
          Entries(
            mode == 1
                ? '${shortDate(start)} – ${shortDate(addDays(start, 6))}'
                : shortDate(date),
            book.range(start, addDays(start, mode == 1 ? 7 : 1)),
            open,
            categories: book.categories,
            trailing: action(S.newEntry, Symbols.add, add),
          ),
        ],
      ),
      2 => Management(store, date, currency, choose, open, edit),
      3 => Shopping(
        cart,
        (total) => edit(Bill(S.purchase, total, day(DateTime.now()))),
      ),
      _ => const Calculators(),
    };
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final compact =
          MediaQuery.sizeOf(context).width < Dim.compact ||
          MediaQuery.textScalerOf(context).scale(TypeSize.body) > TypeSize.lead;
      final user = widget.sync?.user;
      final name = user?.displayName ?? user?.email ?? '';
      final photo = user?.photoURL;
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Dim.rail),
              child: Column(
                children: [
                  Padding(
                    padding: Pad.page,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            [S.home, S.dates, S.accounts, S.cart, S.tools][tab],
                            style: Type.heading,
                          ),
                        ),
                        if (tab < 3)
                          action(
                            S.assistant,
                            Symbols.assistant,
                            () => sheet(
                              context,
                              Assistant(store.book, currency, edit),
                            ),
                          ),
                        IconButton(
                          tooltip: S.settings,
                          onPressed: () => sheet(
                            context,
                            Settings(
                              store,
                              widget.sync,
                              widget.account,
                              widget.theme,
                              currency,
                              (v) {
                                store.box.put('currency', v);
                                setState(() => currency = v);
                              },
                              widget.changeTheme,
                            ),
                          ),
                          icon: name.isEmpty
                              ? const Mark(Symbols.settings)
                              : CircleAvatar(
                                  radius: Dim.avatar / 2,
                                  foregroundImage: photo == null
                                      ? null
                                      : NetworkImage(photo),
                                  child: Text(
                                    name.characters.first.toUpperCase(),
                                  ),
                                ),
                        ),
                        if (tab < 3)
                          if (compact)
                            IconButton.filled(
                              tooltip: S.newEntry,
                              style: IconButton.styleFrom(
                                backgroundColor: InkTone.lime,
                              ),
                              onPressed: add,
                              icon: const Mark(
                                Symbols.add,
                                color: InkTone.black,
                              ),
                            )
                          else
                            primary(S.newButton, add, glyph: Symbols.add),
                      ],
                    ),
                  ),
                  if (store.scheduleError)
                    Text(
                      S.scheduleError,
                      style: TextStyle(color: context.error),
                    ),
                  if (store.status == SyncState.offline ||
                      store.status == SyncState.conflict)
                    TextButton(
                      onPressed: () => store.status == SyncState.conflict
                          ? resolve(context, widget.sync!)
                          : widget.sync?.run(),
                      child: Text(
                        S.sync[store.status.index],
                        style: TextStyle(color: context.error),
                      ),
                    ),
                  Expanded(
                    child: tab == 3
                        ? Padding(padding: Pad.page, child: page())
                        : ListView(
                            key: ValueKey(tab),
                            padding: Pad.page,
                            children: [page()],
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: Material(
          color: context.surface,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: Pad.tile,
              child: Row(
                children: [
                  for (final e in S.tabs.indexed)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: e.$1 == tab,
                        label: e.$2,
                        child: InkWell(
                          onTap: () => setState(() => tab = e.$1),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            spacing: Gap.xs,
                            children: [
                              Container(
                                width: Dim.tap,
                                height: Gap.wide,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: Corners.pill,
                                  color: tab == e.$1 ? InkTone.lime : null,
                                ),
                                child: Mark(
                                  Symbols.tabs[e.$1],
                                  color: tab == e.$1
                                      ? InkTone.black
                                      : context.secondary,
                                ),
                              ),
                              ExcludeSemantics(
                                child: Text(
                                  e.$2,
                                  style: Type.small.copyWith(
                                    color: tab == e.$1
                                        ? context.ink
                                        : context.secondary,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
