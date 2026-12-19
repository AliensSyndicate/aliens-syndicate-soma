import 'package:flutter/material.dart';

import '../design/ui.dart';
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
  const Shell(this.store, this.account, this.sync, {super.key});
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
        if (await confirmMovement(
              context,
              S.settle,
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

  Future<bool> edit(Bill b, [Frequency frequency = Frequency.monthly]) async =>
      await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => Editor(store, b, frequency: frequency),
        ),
      ) ??
      false;
  Future<void> create() async {
    switch (tab) {
      case 3:
        final changed = await editCart(context, cart, currency: currency);
        if (changed && mounted) setState(() {});
      case 4:
        await sheet(
          context,
          title: S.newCalculation,
          size: SheetSize.full,
          child: Calculators(currency: currency),
        );
      default:
        await edit(Bill('', 0, day(DateTime.now()), currency: currency));
    }
  }

  void choose(DateTime d) => setState(() => date = d);
  void open(Occurrence o) => details(context, store, o);
  Widget page() {
    final book = store.book;
    final start = mode == 1 ? weekStart(date) : date;
    return switch (tab) {
      0 => Home(book, date, currency, open, choose),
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
          ),
        ],
      ),
      2 => Management(store, date, currency, choose, open, edit),
      3 => Shopping(
        cart,
        (total) => edit(
          Bill(S.purchase, total, day(DateTime.now()), currency: currency),
        ),
        currency: currency,
      ),
      _ => Calculators(currency: currency),
    };
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final user = widget.sync?.user;
      final name = user?.displayName ?? user?.email ?? '';
      final photo = user?.photoURL;
      return PageFrame(
        header: PageHeader(
          title: [S.home, S.dates, S.accounts, S.cart, S.tools][tab],
          name: name,
          photo: photo,
          settings: () => sheet(
            context,
            title: S.settings,
            child: Settings(store, widget.sync, widget.account, currency, (v) {
              store.box.put('currency', v);
              setState(() => currency = v);
            }),
          ),
          assistant: tab < 3
              ? () => sheet(
                  context,
                  title: S.assistant,
                  size: SheetSize.full,
                  child: Assistant(store.book, currency, edit),
                )
              : null,
        ),
        alerts: [
          if (store.scheduleError) ErrorLabel(S.scheduleError),
          if (store.status == SyncState.offline ||
              store.status == SyncState.conflict)
            textAction(
              onPressed: () => store.status == SyncState.conflict
                  ? resolve(context, widget.sync!)
                  : widget.sync?.run(),
              title: S.sync[store.status.index],
              destructive: true,
            ),
        ],
        navigation: TabBarMenu(
          createLabel: switch (tab) {
            3 => S.addItem,
            4 => S.newCalculation,
            _ => S.newEntry,
          },
          onCreate: create,
          labels: S.tabs,
          icons: Symbols.tabs,
          tab: tab,
          onSelect: (index) => setState(() => tab = index),
        ),
        scrollable: tab != 3,
        pageKey: ValueKey(tab),
        child: page(),
      );
    },
  );
}
