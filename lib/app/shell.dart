import 'package:flutter/material.dart';

import '../design/ui.dart';
import '../features/calendar/calendar.dart';
import '../features/finance/data/store.dart';
import '../features/finance/domain/ledger.dart';
import '../features/finance/domain/dates.dart';
import '../features/finance/presentation/editor.dart';
import '../features/finance/presentation/management.dart';
import '../features/home/home.dart';
import '../features/home/search.dart';
import '../features/shopping/cart.dart';
import '../features/shopping/page.dart';
import '../features/calculators/page.dart';
import '../features/auth/account.dart';
import '../features/auth/forms.dart';
import '../features/notifications/background_settle.dart';
import '../features/settings/settings.dart';
import '../features/settings/settings_page.dart';

class Shell extends StatefulWidget {
  final Store store;
  final Account? account;
  final Sync? sync;
  final CartStore? carts;
  const Shell(this.store, this.account, this.sync, {super.key, this.carts});
  @override
  State<Shell> createState() => ShellState();
}

class ShellState extends State<Shell>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  int tab = 0, mode = 2, filter = 0, calculation = -1;
  // 1 = cabeçalho inteiro à mostra, 0 = escondido.
  late final reveal = AnimationController(
    vsync: this,
    value: 1,
    duration: Motion.slide,
  );
  bool revealing = false;

  DateTime date = day(DateTime.now());
  late final CartStore carts = widget.carts ?? CartStore();
  int previousTab = 0;
  void openSettings() {
    if (tab != 5) previousTab = tab;
    navigators[(5, 0)]?.currentState?.popUntil((route) => route.isFirst);
    setState(() => tab = 5);
  }

  Settings settingsPanel() =>
      Settings(store, carts, widget.sync, widget.account, currency, (v) {
        store.box.put('currency', v);
        setState(() => currency = v);
      });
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
    reveal.dispose();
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
    try {
      final id = response.payload;
      if (response.actionId == settleAction && id != null) {
        await store.settle(id);
      } else if (mounted) {
        setState(() => tab = 2);
      }
    } catch (_) {
      if (mounted) message(context, S.error);
    }
  }

  // Cada aba visitada mantém suas rotas. Calculadoras têm formulários independentes.
  final navigators = <(int, int), GlobalKey<NavigatorState>>{};
  (int, int) get branch => (tab, tab == 4 ? calculation : 0);
  NavigatorState get active => navigators[branch]!.currentState!;

  Future<bool> edit(Bill b, [Frequency frequency = Frequency.monthly]) async =>
      await active.push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => Editor(store, b, frequency: frequency),
        ),
      ) ??
      false;
  bool creating = false;
  Future<void> create() async {
    setState(() => tab = 2);
    if (creating) return;
    creating = true;
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (mounted && tab == 2) {
        await edit(Bill('', 0, day(DateTime.now()), currency: currency));
      }
    } finally {
      creating = false;
    }
  }

  final shoppingKey = GlobalKey<ShoppingState>();

  void createCart() {
    setState(() => tab = 3);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => shoppingKey.currentState?.create(),
    );
  }

  final entriesKey = GlobalKey();
  double entriesExtent = Dim.entriesHeader;

  // Mede a altura real do cabeçalho, que cresce com o texto ampliado.
  void measureEntries() {
    final height = entriesKey.currentContext?.size?.height;
    if (mounted && height != null && height != entriesExtent) {
      setState(() => entriesExtent = height);
    }
  }

  Widget entriesHeader() => Column(
    key: entriesKey,
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: Pad.page,
        child: Row(
          children: [
            Expanded(child: Text(S.accounts, style: Type.heading)),
            captionAction(onPressed: create, title: S.create),
          ],
        ),
      ),
      FilterTabs(
        labels: S.filters,
        index: filter,
        onChanged: (v) {
          setState(() => filter = v);
          reveal.value = 1;
        },
      ),
    ],
  );

  // O cabeçalho acompanha o dedo: esconde ao descer a lista, volta ao subir
  // e, ao soltar, termina o movimento com animação.
  bool collapse(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    if (n is ScrollUpdateNotification && n.scrollDelta != null) {
      final delta = n.scrollDelta!;
      if (n.metrics.pixels <= 0) {
        reveal.value = 1;
      } else if (!n.metrics.outOfRange && delta != 0) {
        revealing = delta < 0;
        reveal.value = (reveal.value - delta / entriesExtent).clamp(0.0, 1.0);
      }
    } else if (n is ScrollEndNotification && reveal.value % 1 != 0) {
      reveal.animateTo(revealing ? 1 : 0, curve: Curves.easeOutCubic);
    }
    return false;
  }

  void choose(DateTime d) => setState(() => date = d);
  void open(Occurrence o) => openEntry(active.overlay!.context, store, o);
  Widget page(int tab, int calculator) {
    if (tab == 2 && this.tab == 2) {
      WidgetsBinding.instance.addPostFrameCallback((_) => measureEntries());
    }
    final book = store.book;
    final start = mode == 1 ? weekStart(date) : date;
    final calendarItems = tab == 1
        ? book.range(start, addDays(start, mode == 1 ? 7 : 1))
        : <Occurrence>[];
    return switch (tab) {
      0 => HomeSearch(
        register: widget.account != null && widget.sync == null
            ? () => openSettingsChild(
                active.overlay!.context,
                'Conta',
                EmailForm(widget.account!, register: true),
              )
            : null,
        book: book,
        carts: carts,
        menu: menu(),
        open: open,
        chooseCart: (id) {
          setState(() => this.tab = 3);
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => shoppingKey.currentState?.selectCart(id),
          );
        },
        child: Home(book, date, currency, open, choose),
      ),
      1 => ResultsView(
        header: Column(
          spacing: Gap.m,
          children: [
            Calendar(
              book,
              date,
              choose,
              mode: mode,
              onMode: (v) => setState(() => mode = v),
            ),
            heading(
              mode == 1
                  ? '${shortDate(start)} – ${shortDate(addDays(start, 6))}'
                  : shortDate(date),
            ),
          ],
        ),
        content: calendarItems.isEmpty
            ? null
            : Entries('', calendarItems, open),
      ),
      2 => Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: collapse,
            child: SwipePages(
              index: filter,
              count: 3,
              topInset: entriesExtent,
              onChanged: (v) {
                setState(() => filter = v);
                reveal.animateTo(1, curve: Curves.easeOutCubic);
              },
              builder: (context, i) => Management(
                store,
                date,
                currency,
                choose,
                open,
                edit,
                filter: i,
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AnimatedBuilder(
              animation: reveal,
              builder: (context, child) => Opacity(
                opacity: reveal.value,
                child: Transform.translate(
                  offset: Offset(0, -(1 - reveal.value) * entriesExtent),
                  child: child,
                ),
              ),
              child: ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: entriesHeader(),
              ),
            ),
          ),
        ],
      ),
      3 => Shopping(carts, store, key: shoppingKey, currency: currency),
      _ => Calculators(
        box: store.box,
        currency: currency,
        mode: calculator,
        onMode: (i) => setState(() => calculation = i),
      ),
    };
  }

  TabBarMenu menu() => TabBarMenu(
    onCalendar: (i) => setState(() {
      tab = 1;
      mode = i;
    }),
    onCalculation: (i) => setState(() {
      tab = 4;
      calculation = i;
    }),
    newEntry: create,
    newCart: createCart,
    openSettings: openSettings,
    onFilter: (value) {
      setState(() {
        tab = 2;
        filter = value;
      });
      reveal.value = 1;
    },
    tab: tab,
    onSelect: (index) => setState(() => tab = index),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      navigators.putIfAbsent(branch, () => GlobalKey<NavigatorState>());
      return Stack(
        fit: StackFit.expand,
        children: [
          for (final index in navigators.keys)
            Offstage(
              key: ValueKey(index),
              offstage: index != branch,
              child: TickerMode(
                enabled: index == branch,
                child: ExcludeFocus(
                  excluding: index != branch,
                  child: NavigatorPopHandler<Object?>(
                    enabled: index == branch,
                    onPopWithResult: (result) {
                      if (index != branch) return;
                      if (tab == 4 && calculation >= 0 && !active.canPop()) {
                        setState(() => calculation = -1);
                        return;
                      }
                      if (tab == 5 && !active.canPop()) {
                        setState(() => tab = previousTab);
                        return;
                      }
                      active.pop(result);
                    },
                    child: Navigator(
                      key: navigators[index],
                      pages: [
                        MaterialPage<void>(
                          child: Builder(
                            builder: (context) =>
                                frame(context, index.$1, index.$2),
                          ),
                        ),
                      ],
                      onDidRemovePage: (_) {},
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );

  Widget frame(BuildContext context, int tab, int calculator) {
    if (tab == 5) {
      return PopScope(canPop: false, child: SettingsPage(settingsPanel()));
    }
    final user = widget.sync?.user;
    final name = user?.displayName ?? user?.email ?? '';
    final photo = user?.photoURL;
    return PageFrame(
      header: switch (tab) {
        2 || 3 => const SizedBox.shrink(),
        4 when calculator < 0 => sectionHeader(S.tools),
        4 => Padding(
          padding: Pad.sheetHeader,
          child: Row(
            children: [
              closeAction(onPressed: () => setState(() => calculation = -1)),
              Expanded(child: Text(S.modes[calculator], style: Type.heading)),
            ],
          ),
        ),
        _ => PageHeader(
          title: tab == 0 ? S.home : S.dates,
          name: name,
          photo: photo,
          settings: user == null ? null : openSettings,
        ),
      },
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
      navigation: menu(),
      scrollable: tab == 4,
      bleed: tab == 2 || tab == 3,
      pageKey: ValueKey(tab),
      child: page(tab, calculator),
    );
  }
}
